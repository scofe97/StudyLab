output "instance_name" {
  description = "lab-net VM 이름"
  value       = google_compute_instance.net_lab.name
}

output "internal_ip" {
  description = "lab-net 내부 IP"
  value       = google_compute_instance.net_lab.network_interface[0].network_ip
}

output "external_ip" {
  description = "lab-net 외부 IP (임시)"
  value       = try(google_compute_instance.net_lab.network_interface[0].access_config[0].nat_ip, null)
}

output "iap_ssh_command" {
  description = "lab-net IAP SSH 접속 명령"
  value       = "gcloud compute ssh ${google_compute_instance.net_lab.name} --tunnel-through-iap --project=${var.project_id} --zone=${var.zone}"
}

output "bootstrap_instructions" {
  description = "scripts/bootstrap-net-lab.sh 복사 및 실행 예시"
  value       = <<-EOT
    # 1. 스크립트 복사 (저장소 루트 기준)
    gcloud compute scp k8s/gcp-lab-infra/scripts/bootstrap-net-lab.sh ${google_compute_instance.net_lab.name}:~/bootstrap-net-lab.sh --tunnel-through-iap --project=${var.project_id} --zone=${var.zone}

    # 2. VM 내부에서 실행
    gcloud compute ssh ${google_compute_instance.net_lab.name} --tunnel-through-iap --project=${var.project_id} --zone=${var.zone} --command="chmod +x ~/bootstrap-net-lab.sh && ~/bootstrap-net-lab.sh"
  EOT
}

output "lifecycle_commands" {
  description = "lab-net 기동·중지·삭제 안내"
  value       = <<-EOT
    # 기동
    gcloud compute instances start ${google_compute_instance.net_lab.name} --project=${var.project_id} --zone=${var.zone}

    # 중지 (디스크 유지, 컴퓨트 과금 중단)
    gcloud compute instances stop ${google_compute_instance.net_lab.name} --project=${var.project_id} --zone=${var.zone}

    # 전체 삭제 (디스크·VPC 포함 과금 종료)
    terraform -chdir=k8s/gcp-lab-infra/net-lab destroy -var="project_id=${var.project_id}"
  EOT
}
