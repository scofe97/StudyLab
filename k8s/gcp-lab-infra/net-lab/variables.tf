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
  description = "net-lab 전용 VPC 서브넷 CIDR"
  type        = string
  default     = "10.201.0.0/24"
}

variable "machine_type" {
  description = "lab-net 머신 타입 (On-Demand)"
  type        = string
  default     = "e2-standard-2"
}

variable "disk_size_gb" {
  description = "lab-net 부팅 디스크 크기 (GB, pd-balanced)"
  type        = number
  default     = 30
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
