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
}

resource "google_compute_network" "vpc" {
  name                    = "lab-net-vpc"
  auto_create_subnetworks = false
}

resource "google_compute_subnetwork" "subnet" {
  name                     = "lab-net-subnet"
  ip_cidr_range            = var.subnet_cidr
  region                   = var.region
  network                  = google_compute_network.vpc.id
  private_ip_google_access = false
}

resource "google_compute_firewall" "allow_iap_ssh" {
  name          = "lab-net-allow-iap-ssh"
  network       = google_compute_network.vpc.name
  direction     = "INGRESS"
  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["net-lab"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

resource "google_compute_firewall" "allow_internal" {
  name          = "lab-net-allow-internal"
  network       = google_compute_network.vpc.name
  direction     = "INGRESS"
  source_ranges = [var.subnet_cidr]
  target_tags   = ["net-lab"]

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

resource "google_compute_instance" "net_lab" {
  name                      = "lab-net"
  machine_type              = var.machine_type
  zone                      = var.zone
  tags                      = ["net-lab"]
  allow_stopping_for_update = true

  boot_disk {
    initialize_params {
      image = local.vm_image
      size  = var.disk_size_gb
      type  = "pd-balanced"
    }
  }

  network_interface {
    network    = google_compute_network.vpc.id
    subnetwork = google_compute_subnetwork.subnet.id

    access_config {}
  }

  metadata = {
    startup-script = local.auto_stop_startup_script
  }
}
