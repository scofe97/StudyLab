variable "project_id" {
  description = "GCP 프로젝트 ID (필수, 기본값 없음)"
  type        = string
}

variable "region" {
  description = "GCP 리전"
  type        = string
  default     = "us-central1"
}

variable "zone" {
  description = "GCP 존"
  type        = string
  default     = "us-central1-a"
}

variable "subnet_cidr" {
  description = "k8s-cluster 전용 VPC 서브넷 CIDR"
  type        = string
  default     = "10.200.0.0/24"
}

variable "worker_count" {
  description = "lab-worker VM 수 (1~3)"
  type        = number
  default     = 1

  validation {
    condition     = var.worker_count >= 1 && var.worker_count <= 3 && floor(var.worker_count) == var.worker_count
    error_message = "worker_count 는 1 이상 3 이하의 정수여야 합니다."
  }
}

variable "bastion_machine_type" {
  description = "lab-bastion 머신 타입 (On-Demand)"
  type        = string
  default     = "e2-small"
}

variable "bastion_disk_size_gb" {
  description = "lab-bastion 부팅 디스크 크기 (GB, pd-standard)"
  type        = number
  default     = 20
}

variable "master_machine_type" {
  description = "lab-master 머신 타입 (On-Demand)"
  type        = string
  default     = "e2-medium"
}

variable "master_disk_size_gb" {
  description = "lab-master 부팅 디스크 크기 (GB, pd-balanced)"
  type        = number
  default     = 30
}

variable "worker_machine_type" {
  description = "lab-worker 머신 타입"
  type        = string
  default     = "e2-standard-4"
}

variable "worker_disk_size_gb" {
  description = "lab-worker 부팅 디스크 크기 (GB, pd-balanced)"
  type        = number
  default     = 40
}

variable "use_spot_worker" {
  description = "lab-worker 를 Spot VM 으로 생성할지 여부 (false 면 On-Demand). 주의: true↔false 전환 시 preemptible·provisioning_model 이 ForceNew 라 lab-worker VM 과 부팅 디스크가 재생성(삭제 후 재생성)됨"
  type        = bool
  default     = true
}

variable "enable_airgap" {
  description = "true 면 lab-master·lab-worker 외부 IP 를 제거하고 외부 Egress 를 차단"
  type        = bool
  default     = false
}

variable "allow_node_iap_ssh" {
  description = "비상 디버깅용 lab-master·lab-worker 직접 IAP SSH 허용 여부 (기본 false, bastion ProxyJump 사용)"
  type        = bool
  default     = false
}

variable "enable_auto_stop" {
  description = "VM 내부 systemd 자동 종료 타이머(lab-auto-stop.timer) 활성화 여부"
  type        = bool
  default     = true
}

variable "auto_stop_calendar" {
  description = "systemd timer OnCalendar 값"
  type        = string
  # 18:00 UTC == 03:00 KST (UTC+9, DST 없음)
  default = "*-*-* 18:00:00 UTC"
}
