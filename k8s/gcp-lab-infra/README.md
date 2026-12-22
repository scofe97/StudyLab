# gcp-lab-infra — GCP 학습용 VM 인프라 (Terraform)

`runners-lab` 의 K8s·PKI/mTLS·리눅스 네트워크 트러블슈팅 실습을 위한 GCP 인프라 코드입니다. 두 개의 독립 루트 모듈(`k8s-cluster/`, `net-lab/`)로 구성되며, Terraform `>= 1.10` 과 `hashicorp/google ~> 6.0` 을 사용합니다.

## 관련 학습 트랙 (`runners-high`)

- `write/_growth/tracks/pki-mtls/goal.md` — 사설 2계층 CA, 폐쇄망 K8s Ingress TLS, `cert-manager`, mTLS 실습 (`k8s-cluster/` 활용)
- `write/_growth/tracks/linux-net-troubleshooting/goal.md` — L2~L4 `containerlab`·`tcpdump`/`tshark`·`conntrack` 진단 (`net-lab/` 활용) 및 K8s/Calico 구간 실습 (`k8s-cluster/` 활용)

## 설계 결정 요약

| 항목 | 합의 내용 |
|---|---|
| `Q0` 작업 범위 | 설계 확정 → Terraform 코드 작성·검증·두 모듈 `plan` 까지 수행 (`apply`/`destroy`·git 커밋 별도 승인) |
| `Q1` 상태 저장 | 로컬 gitignored state 로 시작 (원격 GCS 백엔드 미생성) |
| `Q2` 모듈 구성 | 역할 기준 중립 이름 2개 독립 루트 모듈 (`k8s-cluster/` 3VM + `net-lab/` 1VM), 월 ₩50,000 예산 준수 |
| `Q3` 보안·프로비저닝 | `0.0.0.0/0` 포트 개방 0개. `lab-bastion`·`lab-net` 은 IAP SSH(`35.235.240.0/20` TCP 22), `lab-master`·`lab-worker` 는 `lab-bastion` ProxyJump 기본(`allow_node_iap_ssh = false`). 웹 UI 는 IAP SSH `-L` 터널. `k8s-cluster` 는 순정 Ubuntu 24.04(K8s/Istio/CI·CD 자동 설치 없음), `net-lab` 만 `scripts/bootstrap-net-lab.sh` 제공 |
| `Q5` 자동 종료 | `metadata = { startup-script = ... }` 로 VM 내부 `systemd` timer(`lab-auto-stop.timer`, 매일 KST 03:00 = `18:00 UTC` `systemctl poweroff`, `Persistent=false`, IAM API 변경 0건) 자동 등록 |
| `Q6` 검증·CI | 두 모듈 모두 `terraform plan`(리소스 생성 0건)까지 검증, `.github/workflows/ci.yml` 미수정 |

## 디렉터리 구성

```text
k8s/gcp-lab-infra/
├── BUILD.bazel                   # .terraform/·*.tfstate*·*.tfvars·*.tfplan 제외 filegroup
├── README.md
├── k8s-cluster/                  # 3VM 독립 루트 모듈 (순정 Ubuntu 24.04)
│   ├── versions.tf
│   ├── variables.tf
│   ├── main.tf
│   ├── outputs.tf
│   ├── terraform.tfvars.example
│   └── .terraform.lock.hcl
├── net-lab/                      # 1VM 독립 루트 모듈 (containerlab L2~L4 전용)
│   ├── versions.tf
│   ├── variables.tf
│   ├── main.tf
│   ├── outputs.tf
│   ├── terraform.tfvars.example
│   └── .terraform.lock.hcl
└── scripts/
    └── bootstrap-net-lab.sh      # lab-net VM 내부 도구 설치 스크립트 (멱등)
```

### `k8s-cluster/` (VPC `lab-k8s-vpc`, `10.200.0.0/24`)

| VM | 기본 사양 | 디스크 | 과금 모델 | 내부 고정 IP | 외부 IP |
|---|---|---|---|---|---|
| `lab-bastion` | `e2-small` | `pd-standard` 20GB | On-Demand | `10.200.0.10` | 있음 |
| `lab-master` | `e2-medium` | `pd-balanced` 30GB | On-Demand | `10.200.0.20` | `enable_airgap` 토글 |
| `lab-worker-1` (`worker_count` 1~3) | `e2-standard-4` | `pd-balanced` 40GB | Spot (`STOP`) 기본 | `10.200.0.30`+ | `enable_airgap` 토글 |

방화벽:
- `lab-k8s-bastion-iap-ssh`: IAP(`35.235.240.0/20`) → `k8s-bastion` TCP 22
- `lab-k8s-allow-internal`: `var.subnet_cidr` 내부 TCP/UDP/ICMP 허용 (ProxyJump, kube-apiserver, etcd, kubelet, NodePort, Calico VXLAN, bind9 DNS, Registry, Istio)
- `lab-k8s-nodes-iap-ssh` (`allow_node_iap_ssh = true` 일 때만 생성): 비상 디버깅용 노드 직접 IAP SSH
- `lab-k8s-airgap-deny-egress`(priority 1000) + `lab-k8s-airgap-allow-internal-egress`(priority 900) (`enable_airgap = true` 일 때만 생성): `master`·`worker` 외부 Egress 차단 및 내부 통신 허용

### `net-lab/` (VPC `lab-net-vpc`, `10.201.0.0/24`)

| VM | 기본 사양 | 디스크 | 과금 모델 | 외부 IP |
|---|---|---|---|---|
| `lab-net` | `e2-standard-2` | `pd-balanced` 30GB | On-Demand | 있음 |

방화벽:
- `lab-net-allow-iap-ssh`: IAP(`35.235.240.0/20`) → `net-lab` TCP 22
- `lab-net-allow-internal`: `var.subnet_cidr` 내부 TCP/UDP/ICMP 허용

## 비용 방어

- 기본 리전은 `us-central1` / `us-central1-a` 입니다.
- `lab-worker` 는 `use_spot_worker = true`(Spot, 선점 시 `STOP`)가 기본입니다.
  - 주의: `use_spot_worker` 를 `true`↔`false` 로 전환하면 GCP `preemptible`·`provisioning_model` 이 ForceNew 이므로 **`lab-worker` VM 과 부팅 디스크가 재생성(삭제 후 재생성)** 됩니다. 디스크를 유지한 in-place 전환은 `machine_type`·`enable_airgap`·`enable_auto_stop` 변경에만 해당합니다.
- 모든 VM 은 `enable_auto_stop = true` 일 때 매일 `18:00 UTC`(KST `03:00`, DST 없음)에 `systemctl poweroff` 를 실행하는 `lab-auto-stop.timer` 를 등록합니다.
  - `Persistent=false` 로 설정되어 있어 전날 꺼진 VM 을 다음날 수동으로 켜도 즉시 종료되지 않습니다.
  - `metadata = { startup-script = ... }` 로 설정되어 있어 `enable_auto_stop` 이나 `auto_stop_calendar` 변경 시 VM 재생성 없이 in-place 갱신됩니다. `terraform apply` 후 VM 재부팅 또는 VM 안에서 `sudo google_metadata_script_runner startup` 실행으로 반영(VM 재생성 없음).
- 중지(`TERMINATED`) 상태에서도 부팅 디스크 요금은 발생할 수 있으므로, 장기간 사용하지 않는 모듈은 `terraform destroy` 로 정리합니다. 현재 구성의 외부 IP 는 임시(ephemeral) IP 이므로 VM 중지(`TERMINATED`) 시 반납되어 고정 IP 유휴 요금이 발생하지 않습니다.

## 사용 절차

### 1. IAP API 활성화 (프로젝트당 1회)

```bash
gcloud services enable iap.googleapis.com --project=your-gcp-project-id
```

### 2. 변수 파일 준비

```bash
cp k8s/gcp-lab-infra/k8s-cluster/terraform.tfvars.example k8s/gcp-lab-infra/k8s-cluster/terraform.tfvars
cp k8s/gcp-lab-infra/net-lab/terraform.tfvars.example k8s/gcp-lab-infra/net-lab/terraform.tfvars
```

각 `terraform.tfvars` 에 실제 `project_id` 만 입력합니다. `terraform.tfvars` 는 `.gitignore` 로 제외됩니다.

### 3. `init` / `plan` / `apply` / `destroy`

모듈별로 독립 실행합니다(`k8s-cluster` 또는 `net-lab`).

```bash
MODULE=k8s/gcp-lab-infra/k8s-cluster   # 또는 k8s/gcp-lab-infra/net-lab

terraform -chdir="$MODULE" init
terraform -chdir="$MODULE" plan
terraform -chdir="$MODULE" apply
terraform -chdir="$MODULE" destroy
```

### 4. 접속 방법 (IAP SSH · `-L` 터널 · ProxyJump)

`k8s-cluster` bastion 접속 및 웹 UI 포트포워딩:

```bash
# Bastion IAP SSH
gcloud compute ssh lab-bastion --tunnel-through-iap --project=your-gcp-project-id --zone=us-central1-a

# 웹 UI 로컬 터널 예시 (8080:localhost:80, 8404:localhost:8404)
gcloud compute ssh lab-bastion --tunnel-through-iap --project=your-gcp-project-id --zone=us-central1-a -- \
  -L 8080:localhost:80 -L 8404:localhost:8404
```

`lab-master`·`lab-worker-1` ProxyJump 접속 예시 (`~/.ssh/config` 미사용 단발 명령):

```bash
ssh -i ~/.ssh/google_compute_engine -o ProxyCommand="gcloud compute ssh lab-bastion --tunnel-through-iap --project=your-gcp-project-id --zone=us-central1-a -- -W %h:%p" <USER>@10.200.0.20
ssh -i ~/.ssh/google_compute_engine -o ProxyCommand="gcloud compute ssh lab-bastion --tunnel-through-iap --project=your-gcp-project-id --zone=us-central1-a -- -W %h:%p" <USER>@10.200.0.30
```

`~/.ssh/config` 에 아래처럼 `IdentityFile` 과 `-W %h:%p` 기반 `ProxyCommand` 를 등록해 두면 `ssh lab-master` / `ssh lab-worker-1` 로 접속할 수 있습니다.

```sshconfig
Host lab-master
  HostName 10.200.0.20
  User <USER>
  IdentityFile ~/.ssh/google_compute_engine
  ProxyCommand gcloud compute ssh lab-bastion --tunnel-through-iap --project=your-gcp-project-id --zone=us-central1-a -- -W %h:%p

Host lab-worker-1
  HostName 10.200.0.30
  User <USER>
  IdentityFile ~/.ssh/google_compute_engine
  ProxyCommand gcloud compute ssh lab-bastion --tunnel-through-iap --project=your-gcp-project-id --zone=us-central1-a -- -W %h:%p
```

`net-lab` 도구 설치 스크립트 복사 및 실행:

```bash
gcloud compute scp k8s/gcp-lab-infra/scripts/bootstrap-net-lab.sh lab-net:~/bootstrap-net-lab.sh \
  --tunnel-through-iap --project=your-gcp-project-id --zone=us-central1-a
gcloud compute ssh lab-net --tunnel-through-iap --project=your-gcp-project-id --zone=us-central1-a \
  --command="chmod +x ~/bootstrap-net-lab.sh && ~/bootstrap-net-lab.sh"
```

### 5. `k8s-cluster` Air-gap 모드 전환

1. 온라인 상태(`enable_airgap = false`)에서 필요한 패키지·컨테이너 이미지·내부 미러 레지스트리 적재를 마칩니다.
2. `k8s-cluster/terraform.tfvars` 에서 `enable_airgap = true` 로 변경하고 `terraform plan` → `terraform apply` 를 실행합니다.
   - `allow_stopping_for_update = true` 설정으로 디스크를 유지한 채 `lab-master`·`lab-worker-*` 의 외부 IP 제거와 Egress 차단 규칙이 적용됩니다.
3. 전환 후에는 `lab-bastion` 을 경유해 내부 IP 로만 접근하며, 비상 디버깅이 필요할 때만 `allow_node_iap_ssh = true` 로 일시 개방합니다.

## 보안 경계 및 검증

- 이 저장소는 공개 저장소입니다. 실제 프로젝트 ID, 계정명, 이메일, 사내 IP/도메인, 비밀값은 코드·예시 파일·문서에 넣지 않습니다.
- `.gitignore` 로 `**/.terraform/`, `*.tfstate`, `*.tfstate.*`, `*.tfvars`(`!*.tfvars.example` 예외), `*.tfplan` 을 차단합니다.
- `BUILD.bazel` 의 `//k8s/gcp-lab-infra:files` 타깃은 명시적 확장자 `glob` 으로 소스·스크립트·문서·`.terraform.lock.hcl` 만 포함합니다.

로컬 검증 명령:

```bash
terraform -chdir=k8s/gcp-lab-infra/k8s-cluster fmt -check -recursive
terraform -chdir=k8s/gcp-lab-infra/net-lab fmt -check -recursive
bash -n k8s/gcp-lab-infra/scripts/bootstrap-net-lab.sh
bazel query //k8s/gcp-lab-infra:all
```
