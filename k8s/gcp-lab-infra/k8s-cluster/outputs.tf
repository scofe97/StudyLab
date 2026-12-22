output "bastion_name" {
  description = "lab-bastion VM 이름"
  value       = google_compute_instance.bastion.name
}

output "bastion_internal_ip" {
  description = "lab-bastion 내부 고정 IP"
  value       = google_compute_address.bastion.address
}

output "master_name" {
  description = "lab-master VM 이름"
  value       = google_compute_instance.master.name
}

output "master_internal_ip" {
  description = "lab-master 내부 고정 IP"
  value       = google_compute_address.master.address
}

output "worker_names" {
  description = "lab-worker VM 이름 목록"
  value       = google_compute_instance.worker[*].name
}

output "worker_internal_ips" {
  description = "lab-worker 내부 고정 IP 목록"
  value       = google_compute_address.worker[*].address
}

output "bastion_iap_ssh_command" {
  description = "lab-bastion IAP SSH 접속 명령"
  value       = "gcloud compute ssh ${google_compute_instance.bastion.name} --tunnel-through-iap --project=${var.project_id} --zone=${var.zone}"
}

output "bastion_ui_tunnel_example" {
  description = "웹 UI 확인용 IAP SSH -L 포트포워딩 예시 (8080:localhost:80, 8404:localhost:8404)"
  value       = "gcloud compute ssh ${google_compute_instance.bastion.name} --tunnel-through-iap --project=${var.project_id} --zone=${var.zone} -- -L 8080:localhost:80 -L 8404:localhost:8404"
}

output "proxyjump_ssh_examples" {
  description = "lab-bastion 경유 master·worker ProxyJump SSH 접속 예시"
  value = {
    for vm in concat([google_compute_instance.master], google_compute_instance.worker) :
    vm.name => "ssh -i ~/.ssh/google_compute_engine -o ProxyCommand=\"gcloud compute ssh ${google_compute_instance.bastion.name} --tunnel-through-iap --project=${var.project_id} --zone=${var.zone} -- -W %h:%p\" <USER>@${vm.network_interface[0].network_ip}"
  }
}

output "instances_start_command" {
  description = "k8s-cluster VM 일괄 기동 명령"
  value       = "gcloud compute instances start ${join(" ", local.all_instance_names)} --project=${var.project_id} --zone=${var.zone}"
}

output "instances_stop_command" {
  description = "k8s-cluster VM 일괄 중지 명령"
  value       = "gcloud compute instances stop ${join(" ", local.all_instance_names)} --project=${var.project_id} --zone=${var.zone}"
}

output "airgap_transition_guide" {
  description = "온라인 준비 완료 후 Air-gap 모드 전환 안내"
  value       = <<-EOT
    1. 온라인 상태에서 패키지·이미지·미러 레지스트리 적재를 완료합니다.
    2. terraform.tfvars(또는 CLI -var)에서 enable_airgap = true 로 바꾼 뒤 terraform plan/apply 를 실행합니다.
       (allow_stopping_for_update = true 이므로 디스크는 유지된 채 master·worker 외부 IP 제거 및 Egress 차단이 적용됩니다.)
    3. 전환 후에는 lab-bastion 을 경유해 내부 IP 로만 접속하고, 필요 시 allow_node_iap_ssh = true 로 비상 IAP SSH 를 일시 개방합니다.
  EOT
}
