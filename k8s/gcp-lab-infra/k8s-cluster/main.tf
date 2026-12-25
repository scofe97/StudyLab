locals {
  vm_image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"

  # IAM API·resource policy 없이 VM 내부 systemd timer 로 일일 자동 종료한다.
  # Persistent=false 로 중지 이후 다음날 수동 기동 시 즉시 poweroff 되는 사고를 막는다.
  auto_stop_enable_script = <<-EOF
    #!/usr/bin/env bash
    set -euo pipefail

    cat >/etc/systemd/system/lab-auto-stop.service <<'UNIT'
    [Unit]
    Description=Power off lab VM on schedule

    [Service]
    Type=oneshot
    ExecStart=/usr/bin/systemctl poweroff
    UNIT

    cat >/etc/systemd/system/lab-auto-stop.timer <<'UNIT'
    [Unit]
    Description=Daily auto-stop timer for lab VM

    [Timer]
    OnCalendar=${var.auto_stop_calendar}
    Persistent=false
    Unit=lab-auto-stop.service

    [Install]
    WantedBy=timers.target
    UNIT

    systemctl daemon-reload
    systemctl enable --now lab-auto-stop.timer
  EOF

  auto_stop_disable_script = <<-EOF
    #!/usr/bin/env bash
    set -euo pipefail

    systemctl disable --now lab-auto-stop.timer 2>/dev/null || true
  EOF

  auto_stop_startup_script = var.enable_auto_stop ? local.auto_stop_enable_script : local.auto_stop_disable_script

  all_instance_names = concat(
    [
      google_compute_instance.bastion.name,
      google_compute_instance.master.name,
    ],
    google_compute_instance.worker[*].name,
  )
}

resource "google_compute_network" "vpc" {
  name                    = "lab-k8s-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "subnet" {
  name                     = "lab-k8s-subnet"
  ip_cidr_range            = var.subnet_cidr
  region                   = var.region
  network                  = google_compute_network.vpc.id
  private_ip_google_access = false
}

resource "google_compute_address" "bastion" {
  name         = "lab-bastion-ip"
  subnetwork   = google_compute_subnetwork.subnet.id
  address_type = "INTERNAL"
  address      = cidrhost(var.subnet_cidr, 10)
  region       = var.region
}

resource "google_compute_address" "master" {
  name         = "lab-master-ip"
  subnetwork   = google_compute_subnetwork.subnet.id
  address_type = "INTERNAL"
  address      = cidrhost(var.subnet_cidr, 20)
  region       = var.region
}

resource "google_compute_address" "worker" {
  count = var.worker_count

  name         = "lab-worker-${count.index + 1}-ip"
  subnetwork   = google_compute_subnetwork.subnet.id
  address_type = "INTERNAL"
  address      = cidrhost(var.subnet_cidr, 30 + count.index)
  region       = var.region
}

resource "google_compute_firewall" "bastion_iap_ssh" {
  name          = "lab-k8s-bastion-iap-ssh"
  network       = google_compute_network.vpc.name
  direction     = "INGRESS"
  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["k8s-bastion"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

# ProxyJump SSH·kube-apiserver 6443·etcd 2379-2380·kubelet 10250·NodePort 30000-32767·
# Calico VXLAN 4789/UDP·bind9 DNS 53·Registry 443/5000·Istio 포트를 서브넷 내부에서만 허용한다.
resource "google_compute_firewall" "allow_internal" {
  name          = "lab-k8s-allow-internal"
  network       = google_compute_network.vpc.name
  direction     = "INGRESS"
  source_ranges = [var.subnet_cidr]
  target_tags   = ["k8s-bastion", "k8s-master", "k8s-worker"]

  allow {
    protocol = "tcp"
  }

  allow {
    protocol = "udp"
  }

  allow {
    protocol = "icmp"
  }
}

# 비상 디버깅 토글 (기본 false). 평시에는 lab-bastion ProxyJump 로만 접근한다.
resource "google_compute_firewall" "nodes_iap_ssh" {
  count = var.allow_node_iap_ssh ? 1 : 0

  name          = "lab-k8s-nodes-iap-ssh"
  network       = google_compute_network.vpc.name
  direction     = "INGRESS"
  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["k8s-master", "k8s-worker"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

# Air-gap 모드에서 master·worker 의 모든 외부 Egress 를 차단한다 (포트 개방이 아닌 deny 규칙).
resource "google_compute_firewall" "airgap_deny_egress" {
  count = var.enable_airgap ? 1 : 0

  name               = "lab-k8s-airgap-deny-egress"
  network            = google_compute_network.vpc.name
  direction          = "EGRESS"
  priority           = 1000
  destination_ranges = ["0.0.0.0/0"]
  target_tags        = ["k8s-master", "k8s-worker"]

  deny {
    protocol = "all"
  }
}

# Air-gap 모드에서도 서브넷 내부 통신(bastion·master·worker 간)은 우선순위 900 으로 허용한다.
resource "google_compute_firewall" "airgap_allow_internal_egress" {
  count = var.enable_airgap ? 1 : 0

  name               = "lab-k8s-airgap-allow-internal-egress"
  network            = google_compute_network.vpc.name
  direction          = "EGRESS"
  priority           = 900
  destination_ranges = [var.subnet_cidr]
  target_tags        = ["k8s-master", "k8s-worker"]

  allow {
    protocol = "all"
  }
}

resource "google_compute_instance" "bastion" {
  name                      = "lab-bastion"
  machine_type              = var.bastion_machine_type
  zone                      = var.zone
  tags                      = ["k8s-bastion"]
  allow_stopping_for_update = true

  boot_disk {
    initialize_params {
      image = local.vm_image
      size  = var.bastion_disk_size_gb
      type  = "pd-standard"
    }
  }

  network_interface {
    network    = google_compute_network.vpc.id
    subnetwork = google_compute_subnetwork.subnet.id
    network_ip = google_compute_address.bastion.address

    access_config {}
  }

  metadata = {
    startup-script = local.auto_stop_startup_script
  }
}

resource "google_compute_instance" "master" {
  name                      = "lab-master"
  machine_type              = var.master_machine_type
  zone                      = var.zone
  tags                      = ["k8s-master"]
  allow_stopping_for_update = true

  boot_disk {
    initialize_params {
      image = local.vm_image
      size  = var.master_disk_size_gb
      type  = "pd-balanced"
    }
  }

  network_interface {
    network    = google_compute_network.vpc.id
    subnetwork = google_compute_subnetwork.subnet.id
    network_ip = google_compute_address.master.address

    dynamic "access_config" {
      for_each = var.enable_airgap ? [] : [1]
      content {}
    }
  }

  metadata = {
    startup-script = local.auto_stop_startup_script
  }
}

resource "google_compute_instance" "worker" {
  count = var.worker_count

  name                      = "lab-worker-${count.index + 1}"
  machine_type              = var.worker_machine_type
  zone                      = var.zone
  tags                      = ["k8s-worker"]
  allow_stopping_for_update = true

  boot_disk {
    initialize_params {
      image = local.vm_image
      size  = var.worker_disk_size_gb
      type  = "pd-balanced"
    }
  }

  network_interface {
    network    = google_compute_network.vpc.id
    subnetwork = google_compute_subnetwork.subnet.id
    network_ip = google_compute_address.worker[count.index].address

    dynamic "access_config" {
      for_each = var.enable_airgap ? [] : [1]
      content {}
    }
  }

  scheduling {
    preemptible                 = var.use_spot_worker
    automatic_restart           = !var.use_spot_worker
    provisioning_model          = var.use_spot_worker ? "SPOT" : "STANDARD"
    instance_termination_action = var.use_spot_worker ? "STOP" : null
  }

  metadata = {
    startup-script = local.auto_stop_startup_script
  }
}
