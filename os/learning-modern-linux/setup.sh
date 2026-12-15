#!/usr/bin/env bash
# 실습 머신 세 대(lml-deb, lml-rocky, lml-ubuntu)를 띄우고 실습에 쓰는 도구를 갖춘다.
# 여러 번 돌려도 된다. 이미 있는 머신·패키지·설정은 건너뛴다.
set -euo pipefail

# 머신이 모르는 터미널 종류면 clear 가 화면을 못 지우므로 xterm-256color 로 바꾸는 두 줄
TERM_FIX='
# lml-lab TERM: 머신에 없는 터미널 종류면 xterm-256color 로 바꾼다
infocmp "$TERM" >/dev/null 2>&1 || export TERM=xterm-256color'

ensure_machine() {  # $1: 이미지, $2: 머신 이름
  if ! orb list | awk '{print $1}' | grep -qx "$2"; then
    orb create "$1" "$2"
  fi
}

ensure_machine debian:bookworm lml-deb
ensure_machine rocky:9 lml-rocky      # rockylinux:9 는 OrbStack 이 받지 않는다
ensure_machine ubuntu:noble lml-ubuntu  # Ubuntu 24.04 LTS

# Debian 이미지에는 rsyslog·logrotate 가 없다. clear 는 ncurses-bin 이 준다
orb -m lml-deb -u root sh -c '
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq >/dev/null
  apt-get install -y -qq rsyslog logrotate ncurses-bin >/dev/null
  systemctl enable --now rsyslog >/dev/null 2>&1'

# Ubuntu 도 Debian 계열이라 같은 패키지 이름을 쓴다
orb -m lml-ubuntu -u root sh -c '
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq >/dev/null
  apt-get install -y -qq rsyslog logrotate ncurses-bin >/dev/null
  systemctl enable --now rsyslog >/dev/null 2>&1'

# Rocky 최소 이미지에는 clear(ncurses)가 없다
orb -m lml-rocky -u root sh -c '
  dnf -y -q install rsyslog logrotate ncurses >/dev/null
  systemctl enable --now rsyslog >/dev/null 2>&1'

for m in lml-deb lml-rocky lml-ubuntu; do
  orb -m "$m" -u root sh -c "grep -q 'lml-lab TERM' /root/.bashrc 2>/dev/null || printf '%s\n' '$TERM_FIX' >> /root/.bashrc"
done

# 확인: 배포판·도구 버전과, 머신이 모르는 TERM 으로 들어와도 clear 가 되는지
for m in lml-deb lml-rocky lml-ubuntu; do
  echo "== $m"
  orb -m "$m" -u root sh -c '
    head -1 /etc/os-release
    systemctl --version | head -1
    rsyslogd -v | head -1
    logrotate --version 2>&1 | head -1
    printf "rsyslog: %s\n" "$(systemctl is-active rsyslog)"'
  orb -m "$m" -u root env TERM=xterm-ghostty bash -ic 'clear >/dev/null && echo "clear: ok (TERM=$TERM)"' 2>/dev/null | tail -1
done
