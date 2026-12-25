# paw — 『Packet Analysis with Wireshark』 실습 랩

『Packet Analysis with Wireshark』의 1~5장 주제를 직접 패킷으로 캡처하고 `tshark`·Wireshark 로 분석하는 실습 폴더입니다. 호스트 환경 차이와 방화벽 부작용을 피하기 위해 Docker Compose 리눅스 컨테이너 안에서 `tcpdump`·`iptables`·`tc netem`·`openssl`·`dnsmasq` 등을 실행하고, 캡처한 `pcap` 파일은 호스트에서 표로 읽어 확인합니다.

## 관련 문서

| 문서 | 경로 |
|---|---|
| 책 정독·실습 노트 (동반 저장소) | [StudyWrite](https://github.com/scofe97/StudyWrite) — `write/02_os/book/paw_packet-analysis-wireshark/` |
| 3장 노트 대응 | `03-01` · `03-02` · `03-03` |
| 4장 노트 대응 | `04-01` ~ `04-05` |
| 5장 노트 대응 | `05-01` ~ `05-04` |

## 하위 디렉터리 구성

| 디렉터리 | 대상 장 | 내용 |
|---|---|---|
| [`00-setup-verify/`](00-setup-verify/) | 1~2장 | 초기 캡처 환경 검증용 `pcapng` 파일 2개 (`en0-http.pcapng`, `lo0-test.pcapng`) |
| [`03-tcp-lifecycle/`](03-tcp-lifecycle/) | 3장 | TCP 연결 생애·비정상 종료·지연/손실 실습. `eclipse-temurin:17-jdk` 기반 2컨테이너(`tcp-server`, `tcp-client`), Java·Go 예제(`src/`, `src-go/`), Linux arm64 빌드 스크립트(`build.sh`), `look.sh`, 캡처 `pcap/` 12개 ([세부 안내](03-tcp-lifecycle/README.md)) |
| [`04-tls/`](04-tls/) | 4장 | TLS 1.2/1.3 핸드셰이크·SNI·정적 RSA·키 로그(`SSLKEYLOGFILE`)·Alert 실습. `ubuntu:24.04` + `openssl`·`curl` 기반 2컨테이너(`tls-server`, `tls-client`), 인증서 생성 스크립트(`make-certs.sh`), `look-tls.sh`, 캡처 `pcap/` 6개, 보강 메모([`reinforce-candidates.md`](04-tls/reinforce-candidates.md)) |
| [`05-dhcp/`](05-dhcp/) | 5장 | DHCP/DHCPv6·릴레이·DNS·HTTP·TLS/CONNECT·DoT·mDNS 실습. `ubuntu:24.04` 기반 2세그먼트(`seg-a`, `seg-b`) 7컨테이너(`dhcp-server`, `dhcp-server2`, `dhcp-client`, `dhcp-client2`, `dhcp-neighbor`, `dhcp-router`, `dhcp-client-b`), 설정 `conf/` 10개, HTTP 서버(`www/server.py`), `serve.sh`, `look-dhcp.sh`, `look.sh`, 캡처 `pcap/` 23개, 실측 메모 `notes-a.md`·`notes-b.md`·`notes-c.md` ([실습 안내](05-dhcp/LAB.md)) |

## 실행 및 검증

### Docker Compose 실습 실행

각 장 명령 블록은 저장소 루트 기준 상대 경로에서 실행합니다. 컨테이너를 올리고 실습이 끝나면 내려 정리합니다.

#### 3장 (`03-tcp-lifecycle`)

Go 판을 쓰려면 먼저 `./build.sh` 로 바이너리를 빌드합니다(`bin/` 은 커밋하지 않습니다).

```bash
cd net/paw/03-tcp-lifecycle
./build.sh
docker compose up -d --build
./look.sh pcap/a3-close20.pcap 'tcp.flags.fin == 1'
docker compose down
```

#### 4장 (`04-tls`)

자체 CA·서버 인증서를 먼저 생성한 뒤 실행합니다.

```bash
cd net/paw/04-tls
./make-certs.sh
docker compose up -d --build
./look-tls.sh pcap/a1-handshake.pcap 'tls.handshake.type == 1'
docker compose down
```

#### 5장 (`05-dhcp`)

`dnsmasq` 를 임대 기록 없이 재기동합니다.

```bash
cd net/paw/05-dhcp
docker compose up -d --build
./serve.sh dhcp-server dhcp-a.conf
./look-dhcp.sh pcap/a1-server.pcap
docker compose down
```

### 저장소(Bazel) 확인

`net/paw/BUILD.bazel` 은 `//tools:defs.bzl` 의 `lab_files()` 매크로를 사용해 파일 묶음(`//net/paw:files`)을 노출합니다.

```bash
bazel query //net/paw:all
```

> 참고: `04-tls/make-certs.sh` 가 생성하는 인증서·개인키(`certs/`)와 실습 중 재캡처하는 임시 파일은 공개 저장소 규칙에 따라 커밋하지 않습니다.
