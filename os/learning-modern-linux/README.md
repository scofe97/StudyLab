# learning-modern-linux — 정독 노트를 리눅스 머신에서 확인하는 랩

『Learning Modern Linux』(Michael Hausenblas, O'Reilly, 2022) 정독 노트가 적은 동작을 실제 리눅스 머신에서 확인합니다. 장마다 노트의 Phase 1 에서 틀렸거나 몰랐던 장면을 골라, 결과를 먼저 예측하고 명령을 직접 돌려 맞대 봅니다.

배포판 기본값이 결과를 가르는 장면이 많아 Debian 12 와 Rocky Linux 9 를 나란히 쓰고, 실무에서 가장 많이 쓰는 Ubuntu 24.04 LTS 를 하나 더 둡니다. 머신은 맥북의 OrbStack 으로 띄웁니다. systemd 가 PID 1 로 도는 머신이어야 journald·rsyslog·logrotate 를 실제 구성 그대로 볼 수 있어서, 컨테이너 대신 OrbStack 머신을 씁니다.

## 관련 문서

| 문서 | 경로 |
|---|---|
| 실습 기록 (장면별 예측·관측·해석) | `~/runners-high/write/02_os/project/learning-modern-linux-lab/` |
| 책 정독 노트 | `~/runners-high/write/02_os/book/learning-modern-linux/` |
| 명령 참조 시트 (journalctl·rsyslog·logrotate) | `~/runners-high/write/02_os/docs/cmd/service/` |

## 버전

| 도구 | 버전 | 출처 | 확인일 |
|---|---|---|---|
| OrbStack | 2.2.5 | <https://orbstack.dev> | 2026-11-16 |
| Debian | 12 (bookworm), systemd 252, rsyslog 8.2302.0, logrotate 3.21.0 | OrbStack 이미지 `debian:bookworm` (rsyslog·logrotate 는 따로 설치) | 2026-11-16 |
| Rocky Linux | 9.8, systemd 252, rsyslog 8.2510.0, logrotate 3.18.0 | OrbStack 이미지 `rocky:9` | 2026-11-16 |
| Ubuntu | 24.04.5 LTS, systemd 255, rsyslog 8.2312.0, logrotate 3.21.0 | OrbStack 이미지 `ubuntu:noble` | 2026-11-16 |

## 실행

```bash
# 머신 세 대(lml-deb·lml-rocky·lml-ubuntu)를 띄우고 rsyslog·logrotate·clear 와 TERM 설정까지 갖춘다 (여러 번 돌려도 된다)
./setup.sh

# 머신 안에서 root 로 명령 하나 실행
orb -m lml-deb -u root journalctl -n 5     # -m: 머신 이름, -u: 사용자

# 머신 안 셸로 들어가기
orb -m lml-rocky -u root

# 실습이 끝나면 지우기
orb delete lml-deb lml-rocky lml-ubuntu
```

## 장별 실습

| 폴더 | 노트 | 확인하는 것 |
|---|---|---|
| `ch08-01-log-flow/` | 08-01 「재는 것은 바깥이고 알고 싶은 것은 안이다」 | 로그 한 줄이 생산 → 수집(journald) → 분배(rsyslog) → 조회 → 정리를 거치는 동안 각 단계의 주체와 저장 자리 |

장 폴더는 실습을 시작할 때 만듭니다. 8장의 다른 노트도 같은 머신을 다시 씁니다.
