# StudyLab (runners-lab)

`StudyLab`(`runners-lab`)은 개념·정독 문서를 정리하는 동반 저장소 **[StudyWrite](https://github.com/scofe97/StudyWrite)** 를 바탕으로, 직접 구현·재현·관측으로 검증하는 Phase 3 실습 코드를 도메인 계층별로 통합 관리하는 공개 모노레포입니다. Bazel(bzlmod) 기반 빌드 시스템으로 패키지 경계, 증분 캐싱, 변경 영향에 따른 선별적 테스트 환경을 유지합니다.

## 대표 실습 하이라이트

| 실습 | 도메인 | 핵심 내용 |
|---|---|---|
| [`k8s/gcp-lab-infra`](k8s/gcp-lab-infra/) | K8s · Infra | GCP 4VM Terraform 모듈(`k8s-cluster/` 3VM + `net-lab/` 1VM) · IAP SSH(`0.0.0.0/0` 미개방) · Air-gap 토글 · Spot 워커 · 매일 자동 종료(`systemd` timer) |
| [`net/podwire`](net/podwire/) | Net · K8s | 기본 CNI 를 끈 kind 클러스터용 학습용 Kubernetes CNI · 모든 패킷 결정을 층·이유와 함께 flow 로그로 기록 |
| [`net/learning-coredns`](net/learning-coredns/) | Net · DNS | 사내 DNS 장애 7종(존 갱신·캐시·레코드 누락·서버 블록·상위 DNS·`auto`·`hosts`) 재현 및 `dig` 원인 진단 |
| [`net/npg`](net/npg/) | Net · Go | Go 기반 장비 프로비저닝 서비스·HTTP 리버스 프록시(`npgproxy`) 단계별 구현 · 설계 판단 ADR 19편(`docs/adr/`) |
| [`os/learning-modern-linux`](os/learning-modern-linux/) | OS · Linux | OrbStack 의 Debian 12·Rocky Linux 9·Ubuntu 24.04 머신 기반 systemd·journald·rsyslog·logrotate 등 리눅스 동작 실습 환경 |

## 전체 실습 목록 (Labs)

| 경로 | 도메인 | 주요 기술 | 한 줄 설명 |
|---|---|---|---|
| [`net/podwire`](net/podwire/) | Network | Go, Kubernetes CNI, netlink, kind | 기본 CNI 를 끈 kind 클러스터에서 CoreDNS 를 포함한 모든 Pod 를 띄우고, 모든 패킷 결정이 어느 층에서 왜 내려졌는지 flow 로그로 남기는 학습용 CNI 입니다. |
| [`net/paw`](net/paw/) | Network | Docker Compose, tshark, tcpdump, Java, Go | 『Packet Analysis with Wireshark』 1~5장 실습으로, 컨테이너에서 TCP 연결 생애·TLS 1.2/1.3·DHCP/DNS/HTTP/mDNS 패킷을 캡처하고 `tshark` 로 분석합니다. |
| [`net/cntd-control-plane`](net/cntd-control-plane/) | Network | traceroute, tcpdump, Open vSwitch | Kurose 『Computer Networking』 5장(제어 평면)의 정독 노트가 적은 동작을 직접 재현해 확인합니다. |
| [`net/npg`](net/npg/) | Network | Go, TCP/UDP/TFTP, HTTP Proxy, Caddy | 『Network Programming with Go』 3~12장을 장비 프로비저닝 서비스와 리버스 프록시 한 벌로 키우는 실습이며, 설계 결정 ADR 19편과 장별 실습(`chapters/`)을 포함합니다. |
| [`net/learning-coredns`](net/learning-coredns/) | Network | CoreDNS, dig, Zonefile | 『Learning CoreDNS』 1~4장을 사내 DNS 장애 7종으로 재현하고 `dig` 와 로그로 원인을 찾는 실습입니다. |
| [`net/ssh-bbs`](net/ssh-bbs/) | Network | Go, SSH | 설계 로드맵 단계 — Go 기반 SSH 레트로 BBS(채팅방·게시판·자료실·도어 게임) 구현으로 SSH·터미널·포트 포워딩·노드 간 복제를 익히는 실습입니다. |
| [`k8s/k8s-in-action`](k8s/k8s-in-action/) | Kubernetes | Kubernetes, kind, Docker, Envoy, Node.js | 《Kubernetes in Action, 2판》 예제 앱(Kiada)을 따라가며 컨테이너·사이드카·probe·lifecycle 을 단계별로 구현한 실습입니다. |
| [`k8s/networking-and-kubernetes`](k8s/networking-and-kubernetes/) | Kubernetes | Go, netns, tcpdump | `01-04.패킷 캡처 실습` 의 다섯 절을 로컬 환경에서 실제로 재현하기 위한 실습 폴더입니다. |
| [`k8s/gcp-lab-infra`](k8s/gcp-lab-infra/) | Kubernetes | Terraform, GCP, IAP SSH, systemd | K8s(`kubeadm` 3VM)·PKI/mTLS·리눅스 네트워크(`containerlab` 1VM) 실습용 GCP Terraform 인프라 모듈(`k8s-cluster/`·`net-lab/`)입니다. |
| [`jvm/jvm-practice`](jvm/jvm-practice/) | JVM | Java 21, Gradle, Bazel | 《JVM 밑바닥까지 파헤치기》 챕터별 메모리·GC·클래스패스 실습 모듈을 모읍니다. |
| [`jvm/thread-per-request`](jvm/thread-per-request/) | JVM | Java 25, Spring Boot, Virtual Threads, Go | 요청당 스레드(Spring 플랫폼·가상 스레드)와 Go 를 같은 부하(작은 요청 대량·느린 요청·큰 응답·SSE)로 재어 비교합니다. |
| [`arch/gateway`](arch/gateway/) | Architecture | Java 25, Spring Boot, Netty, Gradle | HTTP 리버스 프록시에서 시작해 API 게이트웨이까지 raw Netty 위에 단계별로 짓는 학습 랩입니다. |
| [`arch/hub`](arch/hub/) | Architecture | Java 25, Spring Boot, PostgreSQL, Gradle | 두 외부 시스템 사이에서 요청을 옮기는 연동 허브의 경계·트랜잭션·동시성 실패를 재현하고 고치는 학습 랩입니다. |
| [`os/learning-modern-linux`](os/learning-modern-linux/) | OS | OrbStack, Linux, systemd, rsyslog | 『Learning Modern Linux』 정독 노트가 적은 동작을 Debian 12·Rocky Linux 9·Ubuntu 24.04 머신에서 예측하고 확인합니다. 첫 실습은 8장 로그 흐름(journald·rsyslog·logrotate)입니다. |
| [`ai/flats`](ai/flats/) | AI | flats(v0.9.1) | gosuda/flats(v0.9.1) 조사·실측 로그·예제 실습 저장소입니다. |

## 빌드 및 시험

```bash
bazel build //...
bazel test //...
```

## 규칙 및 가이드

저장소 구조 규칙, 도메인 축 배치 기준, 네이밍 및 빌드 컨벤션, 공개 저장소 준수 사항은 [AGENTS.md](AGENTS.md)를 참고하시기 바랍니다. 라이선스는 [MIT License](LICENSE)를 따릅니다.
