# Current Plan — Multiplayer Cycle

기준: **2026-10-05 현재 Repository**. 목표는 [CURRENT_GOAL.md](CURRENT_GOAL.md), 장기 규칙은 [AGENTS.md](AGENTS.md), 구현·검증 이력은 [STATUS.md](STATUS.md)를 따른다. **MP0 문서 전환, MP1 Transport 및 MP2 2인 Lobby 구현·localhost 검증 완료. 다음 실행 Batch는 정확히 MP3 — 실제 네트워크 검증**이다. MP1/MP2 근거와 실행 방법은 STATUS를 따른다. MP3 로컬 회귀/환경 조사만 수행했으며 **MP3 미완료: 두 PC LAN 및 인터넷 검증 대기**다. 다음 실행 범위는 MP3 잔여 검증이며 MP4를 자동 시작하지 않는다.

## 공통 범위

- 기존 Single Player Stage 1~16과 저장/게임플레이를 보존하고 Online Co-op은 별도 모드로 개발한다.
- Godot 4.7.2 Stable ENet, 2인 Listen Server(Host PC = 서버 + Player 1, Client = Player 2), Host authoritative를 기본으로 한다.
- MP1 기본 포트는 UDP 7777이다. IP 직접 입력 Join 한 구조로 localhost / LAN / 공인 IP / 가상 LAN IP를 처리한다. Hamachi/Tailscale 전용 코드나 전용 서버·Relay·Matchmaking·Room Code 서버·NAT Punch-through를 추가하지 않는다.
- Client 요청과 Host 확정 상태를 구분한다. 현재 규칙/맵·Graph 공유·EDIT/PLAY와 Gameplay HUD는 미확정이며 MP4 사용자 승인 전 기존 Player/Graph/Stage를 네트워크화하지 않는다.
- 한 번에 지정 Batch 하나만 수행한다. 기존 Physics/Graph Collision을 가짜 판정으로 대체하지 않는다. 기존 전체 Regression·직접 플레이/청취·최종 Polish/Build 잔여는 [PLAN.md](PLAN.md)에 보존한다.

## MP3 — 실제 네트워크 검증

범위: 같은 LAN의 두 PC 및 가능하면 서로 다른 네트워크의 직접 IP 테스트. 가상 LAN IP도 같은 Join 구조로 검증하며 도구 전용 기능은 구현하지 않는다.

완료 조건:

- Host/Join·Ping-Pong·Lobby·Ready·연결 해제 결과를 환경별로 기록한다.
- localhost / LAN / 인터넷을 구분하고 방화벽/NAT 등 도달성 문제를 게임 로직 오류와 구분한다. 공인 IP 입력만으로 모든 환경의 연결을 보장하지 않는다.
- 인터넷 테스트를 수행할 환경이 없거나 연결 제한이 있으면 미실행/환경 제한과 재현 조건을 남긴다. LAN/localhost 결과로 인터넷 성공을 선언하지 않는다.
- 두 PC 실제 화면·사용 경험은 사용자 직접 확인 항목으로 남긴다. 네트워크 제한을 모두 우회하는 기능으로 범위를 확대하지 않는다.

### MP3 잔여 실행 절차 — 두 PC 사용자 검증

2026-10-05 Codex 실행 결과: localhost MP1/MP2 pair·parse/Scene·영향 범위 Single Player 회귀 PASS. LAN/인터넷/가상 LAN은 미실행이며 PASS가 아니다. 상세 근거는 [STATUS.md](STATUS.md)의 최신 MP3 기록을 따른다. 아래 실제 두 PC 결과를 확보하기 전 MP3를 완료로 바꾸지 않는다.

1. 두 PC에 같은 Repository 버전과 Godot 4.7.2 Stable을 준비한다. 각각 `scenes/online_transport.tscn`을 에디터 F6 또는 `godot --path . --log-file <각-PC의-쓰기-가능한-절대-로그-경로> res://scenes/online_transport.tscn`으로 실행한다. `godot`은 해당 PC 실제 실행 파일 경로로 대체한다. 기존 Home 메뉴에는 Online 진입 버튼이 없으며 과거 export Build를 현재 Transport/Lobby 검증 대상으로 추정하지 않는다.
2. **LAN:** Host PC에서 HOST를 누른 뒤 `ipconfig`의 활성 NIC IPv4를 확인한다. Client PC는 그 주소를 직접 입력하고 JOIN한다. 이번 로컬 조사 주소 `172.30.1.61`은 당시 Wi-Fi 주소일 뿐 고정 주소가 아니다. `127.0.0.1`은 자기 PC이며 Host LAN 주소나 공유기 주소를 대신하지 않는다. 두 PC의 IP/서브넷·실제 라우팅과 게스트 Wi-Fi/AP isolation을 확인한다.
3. 아래 공통 체크리스트를 양쪽 화면에서 수행하고 시간·Godot/Repository 버전·Host/Client IP·포트·로그·각 항목 결과를 기록한다. LAN에서 실패하면 원인 확인 전 인터넷 성공을 추정하지 않는다.
4. **인터넷(가능한 경우):** Client를 Host와 다른 네트워크(예: 휴대전화 핫스팟)에 연결한다. Host 공유기의 WAN IPv4가 외부에 보이는 공인 IPv4인지 확인하고, 공유기에서 **외부 UDP 7777 → Host 현재 LAN IPv4의 UDP 7777**로 포트포워딩한다. Host 주소 변경에 대비해 DHCP 예약 등으로 매핑 대상을 유지한다. 공유기/Windows 방화벽 허용도 확인한 뒤 Client가 Host 공인 IP로 JOIN하고 같은 체크리스트를 반복한다. 같은 LAN에서 공인 IP로 접속하면 NAT loopback 검사일 수 있으므로 서로 다른 네트워크 검증으로 기록하지 않는다. UDP 사용과 포트포워딩 근거는 [Godot 공식 네트워크 문서](https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html)를 따른다.
5. **가상 LAN(이미 사용 가능한 경우만):** Host의 가상 NIC IP를 동일 입력창에 넣고 동일 체크리스트를 수행한다. 가상 네트워크 라우팅/접근 정책과 해당 Windows 방화벽 프로필을 확인하고 결과를 일반 LAN/인터넷과 별도 기록한다. Hamachi/Tailscale 전용 코드·설치·Relay/NAT 우회 기능을 추가하지 않는다.

공통 체크리스트:

- Host 생성 → Client 입장: Player 1 HOST / Player 2 CLIENT, 처음 Client Not Ready가 양쪽에 일치한다.
- 양쪽에서 PING을 각각 누르고 상대의 Pong 및 timeout 여부를 기록한다.
- Host와 Client 각각 Ready → Not Ready를 변경하고 양쪽 표시가 Host 확정 상태에 맞게 동기화되는지 확인한다. 양쪽 Ready여도 Lobby에 머물며 Gameplay 시작은 없다.
- Client 연결 해제: Host는 방을 유지하고 Client 참가자/Ready를 제거한다. 재입장한 Client는 Not Ready이며 Host 자신의 Ready는 유지된다.
- Host 방 종료: Client 연결과 양쪽 Lobby 상태가 정리된다. 다시 HOST/JOIN하고 Ready까지 도달한다.

### UDP 7777 / Windows 방화벽 확인

- Host 실행 중 PowerShell `Get-NetUDPEndpoint -LocalPort 7777 | Select-Object LocalAddress,LocalPort,OwningProcess` 또는 `netstat -ano -p udp | Select-String ':7777\s'`로 바인딩을 확인한다. `Get-Process -Id <OwningProcess> | Select-Object Name,Path`로 실제 Godot 실행 파일을 확인한다. console 실행기의 PID와 실제 UDP 소유 PID는 다를 수 있다. 바인딩 성공만으로 원격 접근 성공을 선언하지 않는다.
- `Get-NetConnectionProfile`로 실제 NIC 프로필을 확인하고 `wf.msc` 인바운드 규칙에서 실제 Godot 실행 파일/UDP 7777/현재 프로필의 허용 및 명시적 차단 정책을 확인한다. `Get-NetFirewallProfile` 또는 `netsh advfirewall show allprofiles`의 기본 정책만으로 유효한 프로그램 허용 규칙을 판정하지 않는다. 이번 Codex에서는 CIM 기반 조회가 Access denied라 활성 프로필/유효 규칙을 확인하지 못했다.
- 필요한 경우 사용자/관리자가 테스트용 허용 규칙을 만든다. 아래는 **신뢰하는 Private LAN일 때만** 관리자 PowerShell에서 사용하는 예다. 다른 프로필이라면 실제 프로필과 테스트 Client IP를 정확히 지정한다. 인터넷 검증에서는 `LocalSubnet` 대신 알려진 Client 공인 IPv4로 범위를 제한하고 실제 Host NIC 프로필을 사용한다. 기존 차단/GPO 정책이 있으면 관리자와 확인한다. 방화벽 전체를 끄지 않는다. Codex는 이 규칙이나 OS 설정을 변경하지 않았다.

```powershell
$mp3GodotExe = '<UDP 소유 프로세스의 실제 Godot exe 절대 경로>'
New-NetFirewallRule -Name 'GraphEscape-MP3-UDP7777-Test' -DisplayName 'Graph Escape MP3 UDP 7777 Test' -Direction Inbound -Action Allow -Protocol UDP -LocalPort 7777 -Program $mp3GodotExe -Profile Private -RemoteAddress LocalSubnet
# 테스트 종료 후 이번에 만든 규칙만 제거
Remove-NetFirewallRule -Name 'GraphEscape-MP3-UDP7777-Test'
```

프로그램·프로필·RemoteAddress 지정 근거: [Microsoft New-NetFirewallRule](https://learn.microsoft.com/en-us/powershell/module/netsecurity/new-netfirewallrule?view=windowsserver2025-ps). Client는 Host IP의 UDP 7777로 접속하며 Host용 포트포워딩을 Client에도 복제할 필요는 없다. 제한된 아웃바운드 정책이 있다면 실제 Godot UDP 허용을 별도로 확인한다. `Test-NetConnection -Port 7777`은 **TCP 검사**이며 ENet UDP 성공/실패 판정에 사용할 수 없다. ICMP ping 역시 UDP Lobby 통신을 증명하지 않는다([Microsoft Test-NetConnection](https://learn.microsoft.com/en-us/powershell/module/nettcpip/test-netconnection?view=windowsserver2025-ps)).

### 실패 분류 / 기록 기준

| 관측 | 우선 확인 / 판정 한계 |
| --- | --- |
| HOST 생성 실패 또는 UDP 7777 바인딩 없음 | Godot 오류·포트 점유·실행 파일/프로세스 확인. 원격 NAT 문제로 먼저 단정하지 않는다 |
| 바인딩은 있지만 원격 연결 timeout | 대상 IP·라우팅·Windows/공유기 방화벽·게스트망 격리·UDP 포워딩을 확인. timeout만으로 게임 로직 또는 환경 원인을 확정하지 않는다 |
| LAN 성공, 다른 네트워크 접속 실패 | NAT/포워딩/상위 공유기/ISP 제한을 우선 조사할 근거지만 패킷 도달/차단 기록 없이 확정하지 않는다 |
| 접속/Ping-Pong 성공 뒤 Ready 표시 불일치 또는 정상 해제 후 상태 잔여 | Transport 도달성만으로 Lobby 정합성을 보증하지 않는다. 양쪽 로그/재현 순서/표시를 수집해 게임 상태 처리 오류 가능성을 별도 조사한다 |
| 공유기 WAN이 사설 IP 또는 100.64.0.0/10, 외부 공인 IP와 불일치 | 상위 NAT/CGN 가능성. 사설 PC LAN 주소만으로 CGN을 판정하지 않는다. 상위 공유기/ISP 관리 여부를 확인하며 포워딩 하나로 해결된다고 보장하지 않는다 |

CGN 공유 주소 범위는 [RFC 6598](https://www.rfc-editor.org/info/rfc6598/)을 따른다. 원인 미확정은 그대로 기록하고 방화벽 차단 로그/패킷 도달 증거를 확보할 수 있을 때만 결론을 좁힌다. LAN·인터넷·가상 LAN 각각 미실행/PASS/FAIL/환경 제한을 분리하며, 실제 원격 시도도 없었던 이번 실행을 인터넷 FAIL로 기록하지 않는다.

## MP4 — 멀티플레이 게임 규칙 설계 (후속 단계)

이 Batch에서 **처음으로** 2인 전용 맵, Graph 공유 방식, EDIT/PLAY 규칙을 결정한다. 검증된 Transport/Lobby를 바탕으로 사용자 검토 가능한 설계를 기존 문서에 반영한다. 새 기능별 GOAL/PLAN을 만들지 않는다.

완료 조건: 2인 역할과 공유 상태·Client 요청/Host 확정 책임·게임 진행/재시도 정책·필요한 HUD를 구체화하고 **사용자 승인을 받는다**. 승인 전 기존 Player/Graph/Stage 네트워크화 또는 Gameplay 구현을 시작하지 않는다.

## MP5 이후 — 승인된 게임 규칙에 따른 단계적 상태 동기화 (후속 단계)

MP4 승인 후에만 실행한다. 승인된 규칙에 필요한 상태를 작은 Batch로 나누고 책임·동기화 대상·검증 조건을 각 Batch에 명시한다. 지금 동기화 방식이나 맵·퍼즐 규칙을 선결정하지 않는다. Host authority와 실제 Physics/Graph Collision을 유지하고 단계마다 Single Player 회귀와 네트워크 환경별 결과를 기록한다.

완료 Batch 사실은 [STATUS.md](STATUS.md), 작업 요약은 [AI_WORKLOG.md](AI_WORKLOG.md)에 반영하고 CURRENT 문서에는 실제 남은 범위만 둔다. commit/push는 명시 요청 시에만 수행한다.
