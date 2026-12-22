#!/usr/bin/env bash
# bootstrap-net-lab.sh — Ubuntu 24.04 amd64 기반 lab-net VM 전용 초기 설치 스크립트 (멱등)
# 설치 항목: docker-ce, containerlab, tshark, tcpdump, mtr-tiny, traceroute,
#            conntrack, iptables, iproute2, jq, netcat-openbsd, curl
set -euo pipefail

if [[ ! -r /etc/os-release ]]; then
  echo "오류: /etc/os-release 를 읽을 수 없습니다. Ubuntu 24.04 amd64 VM 에서 실행하세요." >&2
  exit 1
fi

# shellcheck disable=SC1091
source /etc/os-release
if [[ "${ID:-}" != "ubuntu" || "${VERSION_ID:-}" != "24.04" ]]; then
  echo "경고: Ubuntu 24.04 대상 스크립트입니다 (현재: ${ID:-unknown} ${VERSION_ID:-unknown})." >&2
fi

ARCH="$(dpkg --print-architecture)"
if [[ "$ARCH" != "amd64" ]]; then
  echo "경고: amd64 대상 스크립트입니다 (현재: ${ARCH})." >&2
fi

echo "[1/5] 기본·네트워크 진단 패키지 설치"
sudo apt-get update -y
# tshark 비대화형 설치: 비루트 캡처 권한(setuid)은 기본 비활성(false)으로 둔다.
echo "wireshark-common wireshark-common/install-setuid boolean false" | sudo debconf-set-selections
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  ca-certificates \
  curl \
  gnupg \
  tshark \
  tcpdump \
  mtr-tiny \
  traceroute \
  conntrack \
  iptables \
  iproute2 \
  jq \
  netcat-openbsd

echo "[2/5] Docker 공식 apt 저장소 설정 및 docker-ce 설치"
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

cat <<EOF | sudo tee /etc/apt/sources.list.d/docker.list >/dev/null
deb [arch=${ARCH} signed-by=/etc/apt/keyrings/docker.asc] https://download.docker.com/linux/ubuntu ${VERSION_CODENAME} stable
EOF

sudo apt-get update -y
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y \
  docker-ce \
  docker-ce-cli \
  containerd.io \
  docker-buildx-plugin \
  docker-compose-plugin

sudo systemctl enable --now docker

echo "[3/5] 현재 사용자 docker 그룹 추가"
TARGET_USER="${SUDO_USER:-$USER}"
if [[ -n "$TARGET_USER" && "$TARGET_USER" != "root" ]]; then
  sudo usermod -aG docker "$TARGET_USER"
  echo "  -> ${TARGET_USER} 를 docker 그룹에 추가했습니다 (재로그인 또는 'newgrp docker' 필요)."
else
  echo "  -> root 실행 감지: docker 그룹 추가를 건너뜁니다."
fi

echo "[4/5] containerlab 공식 apt 저장소 설정 및 설치"
echo "deb [trusted=yes] https://netdevops.fury.site/apt/ /" | sudo tee /etc/apt/sources.list.d/netdevops.list >/dev/null
sudo apt-get update -y
sudo DEBIAN_FRONTEND=noninteractive apt-get install -y containerlab

echo "[5/5] 설치 버전 확인"
echo "docker:       $(docker --version)"
echo "containerlab: $(containerlab version --short)"
echo "tshark:       $(tshark --version | head -n 1)"
echo "tcpdump:      $(tcpdump --version 2>&1 | head -n 1)"
echo "mtr-tiny:     $(mtr --version | head -n 1)"
echo "traceroute:   $(traceroute --version 2>&1 | head -n 1)"
echo "conntrack:    $(conntrack --version 2>&1 | head -n 1)"
echo "iptables:     $(iptables --version)"
echo "iproute2:     $(ip -V)"
echo "jq:           $(jq --version)"
echo "netcat:       netcat-openbsd $(dpkg-query -W -f='${Version}' netcat-openbsd)"
echo "curl:         $(curl --version | head -n 1)"
