# 18 — PoC Register

**Status:** DRAFT / execution limited by hardware
**Date:** 2026-11-30
**Rule:** A PoC is evidence only for the hypothesis it was designed to test. A mock/emulator result is
`LOGIC-ONLY`. No PoC may be marked `PASSED` without artefacts in `poc-results/`.

Status values: `PLANNED`, `READY`, `IN_PROGRESS`, `PASSED`, `FAILED`, `BLOCKED`, `NOT_APPLICABLE`.

## Execution constraints observed at start

- No valid Apple code-signing identity.
- No connected iPhone; no simulator runtime listed.
- No Windows host, Smart TV, or console attached.
- No Family Controls entitlement or Apple Developer team confirmed.
- Docker is available on the research workstation, so local network/time/deployment logic PoCs may run.
- No real LLM API key is assumed; external-LLM PoCs are `BLOCKED` until the owner provides a key or
  an approved test endpoint.

## P0 PoCs

| ID | Hypothesis | REQ | Target | Status | Blocker / next action | Pass criterion |
|---|---|---|---|---|---|---|
| IOS-POC-001 | HYP-001 | REQ-045 | iPhone (real, child account) | BLOCKED | Need device, paid team, Family Controls entitlement, permission | Selected app is shielded; unselected app works |
| IOS-POC-002 | HYP-002 | REQ-018 | iPhone (real) | BLOCKED | Same as above | App clears its own shield programmatically |
| IOS-POC-003 | HYP-003 | REQ-020 | iPhone (real) | BLOCKED | Same as above | Shield returns at expiry without foreground app launch |
| IOS-POC-004 | HYP-003 | REQ-019/022 | iPhone (real, airplane mode) | BLOCKED | Same as above | Offline lease expires and shield returns |
| IOS-POC-005 | HYP-004 | REQ-006/030 | iPhone (real) + server | BLOCKED | Same as above + push capability | Remote grant/revoke applies within stated bound, or limitation documented |
| IOS-POC-006 | HYP-022 | REQ-021 | iPhone (real) | BLOCKED | Same as above | Reboot preserves restriction / valid lease |
| IOS-POC-007 | HYP-007 | REQ-056..058 | iPhone (real) | BLOCKED | Same as above | Child cannot remove/revoke without parent gate; detection works |
| IOS-POC-008 | HYP-006 | REQ-054 | iPhone (real) | BLOCKED | Same as above | Usage summary matches observed use within tolerance |
| IOS-POC-009 | HYP-005 | REQ-090 | iPhone (real, family distribution) | BLOCKED | Need Apple Developer account/team and test devices | App installs and runs for ≥30 days via lawful path |
| WIN-POC-001 | HYP-008 | REQ-047 | Windows 10/11 child account | BLOCKED | Need Windows host/VM and edition | Selected app blocked; other apps run |
| WIN-POC-002 | HYP-010 | REQ-018/029 | Windows | BLOCKED | Need host | Parent/child can grant bounded unlock |
| WIN-POC-003 | HYP-010 | REQ-020 | Windows | BLOCKED | Need host | Restriction returns at expiry |
| WIN-POC-004 | HYP-008 | REQ-065 | Windows + network | BLOCKED | Need host + router | Web entertainment limited; education works |
| WIN-POC-005 | HYP-008 | REQ-048 | Windows offline game | BLOCKED | Need host + offline game | Offline game blocked without network |
| WIN-POC-006 | HYP-010 | REQ-022/023 | Windows offline | BLOCKED | Need host | No indefinite unlock when server unreachable |
| WIN-POC-007 | HYP-022 | REQ-021 | Windows | BLOCKED | Need host | Reboot restores restriction |
| WIN-POC-008 | HYP-009 | REQ-053/054 | Windows | BLOCKED | Need host | Active use measured; safe stop tested |
| WIN-POC-009 | HYP-008 | REQ-056 | Windows standard user | BLOCKED | Need host | Child cannot stop/remove control via normal UI |
| MAC-POC-001 | HYP-011 | REQ-049 | MacBook (real) | BLOCKED | Need macOS test device/entitlement decision | Selected app blocked without MDM |
| MAC-POC-002 | HYP-011 | REQ-050 | MacBook | BLOCKED | Same | Selected web domains limited |
| MAC-POC-003 | HYP-011 | REQ-018 | MacBook | BLOCKED | Same | Bounded unlock works |
| MAC-POC-004 | HYP-011 | REQ-020 | MacBook | BLOCKED | Same | Auto re-lock at expiry |
| MAC-POC-005 | HYP-011 | REQ-022 | MacBook offline | BLOCKED | Same | Offline expiry bounded |
| MAC-POC-006 | HYP-022 | REQ-021 | MacBook | BLOCKED | Same | Reboot recovery |
| MAC-POC-007 | HYP-023 | REQ-054 | MacBook | BLOCKED | Same | Usage measurement viable |
| MAC-POC-008 | HYP-024 | REQ-091 | MacBook | BLOCKED | Same + signing/notarization | Install/update path works for family |
| TV-POC-001 | HYP-012 | REQ-051 | Actual TV | BLOCKED | Need TV model/platform | Per-app/limit control via documented path |
| TV-POC-002 | HYP-012 | REQ-051 | Actual TV | BLOCKED | Same | Programmatic app launch/close or documented impossibility |
| TV-POC-003 | HYP-012 | REQ-054 | Actual TV | BLOCKED | Same | Active app/time observable |
| TV-POC-004 | HYP-012 | REQ-018 | Actual TV | BLOCKED | Same | Bounded unlock possible |
| TV-POC-005 | HYP-025 | REQ-006 | Shared TV | BLOCKED | Same | User/session identity reliable or explicitly impossible |
| TV-POC-006 | HYP-012 | REQ-064 | Actual TV | BLOCKED | Same | Input/source switching addressed |
| CON-POC-001 | HYP-013 | REQ-052 | Actual console | BLOCKED | Need console model/account | Time limit change via official path |
| CON-POC-002 | HYP-013 | REQ-052 | Actual console | BLOCKED | Same | Additional time grant works |
| CON-POC-003 | HYP-013 | REQ-054 | Actual console | BLOCKED | Same | Usage stats obtainable |
| CON-POC-004 | HYP-013 | REQ-048 | Actual console offline | BLOCKED | Same | Offline playtime restricted |
| CON-POC-005 | HYP-025 | REQ-006 | Shared console | BLOCKED | Same | Per-user accounting reliable or impossible |
| CON-POC-006 | HYP-013 | REQ-021 | Actual console | BLOCKED | Same | Official API/ToS assessment and automation boundary |
| TIME-POC-001 | HYP-014 | REQ-011..016 | Logic model | PASSED (LOGIC-ONLY) | stdlib run; see poc-results/time-poc-results.json | No negative balance / no double-spend under concurrency |
| TIME-POC-002 | HYP-014 | REQ-013/014 | Logic model | PASSED (LOGIC-ONLY) | refund-once, cap, over-report cases pass | Reservation/commit/release invariants hold |
| TIME-POC-003 | HYP-014 | REQ-019/022/024 | Logic model | PASSED (LOGIC-ONLY) | rollback/jump/frozen/reboot cases pass | Clock tamper and offline lease bounds hold |
| TIME-POC-004 | HYP-014 | REQ-025/026 | Logic model | PASSED (LOGIC-ONLY) | refund once; lease bound to child+device | Revocation/concurrency semantics hold |
| TIME-POC-005 | HYP-014 | REQ-023 | Logic model | PASSED (LOGIC-ONLY) | 200 random clock-walk trials, 0 violations | Server outage never yields unbounded unlock |
| SEC-POC-001 | HYP-020 | REQ-061..063 | Threat tabletop | BLOCKED | Need actual devices for empirical test | Bypass checklist executed and recorded |
| SEC-POC-002 | HYP-014 | REQ-015/016 | Logic model | PASSED (LOGIC-ONLY) | HMAC receipt replay/forgery/cross-child rejected | Replay/lease-boundary attacks rejected |
| SEC-POC-003 | HYP-007 | REQ-057 | Actual device | BLOCKED | Need device | Deletion/revocation test |
| SEC-POC-004 | HYP-020 | REQ-070/071 | Design review | READY | None | No covert-surveillance design pattern found |
| EDU-POC-001 | HYP-016 | REQ-034 | Local code | PASSED (LOGIC-ONLY) | exact rational + symbolic sampling | Math/closed answers checked deterministically |
| EDU-POC-002 | HYP-016 | REQ-033 | Local code | PASSED (LOGIC-ONLY) | 3-correct step, bounded 1..10 | Adaptive difficulty responds to performance |
| EDU-POC-003 | HYP-016 | REQ-035/039 | LLM endpoint | BLOCKED | Need approved API key/endpoint | Rubric judging + injection resistance measured |
| EDU-POC-004 | HYP-016 | REQ-039 | Local code | PASSED (LOGIC-ONLY) | injection bounded per item; ledger unreachable | Reward receipt cannot be forged by child input |
| EDU-POC-005 | HYP-030 | REQ-040 | Voice stack | BLOCKED | Need mic consent/stack decision | Oral check viable and privacy-safe |
| NET-POC-001 | HYP-015 | REQ-065 | Local Docker | READY | Docker image pull | DNS filtering blocks test domain; allowlist works |
| NET-POC-002 | HYP-015 | REQ-067 | Local Docker | READY | Same | DoH/DoT/QUIC limitation reproduced |
| NET-POC-003 | HYP-015 | REQ-066 | Router | BLOCKED | Need router | Per-device policy via API works |
| NET-POC-004 | HYP-015 | REQ-069 | Home network | BLOCKED | Need router | False-positive/allowlist test |
| NET-POC-005 | HYP-015 | REQ-061 | Home network | BLOCKED | Need router/mobile | VPN/mobile-data bypass demonstrated/accepted |
| DEP-POC-001 | HYP-018 | REQ-080 | Synology/Docker | BLOCKED | Need NAS access details | Compose deployment reproducible |
| DEP-POC-002 | HYP-018 | REQ-082 | Local Docker | READY | None | Backup/restore drill passes |
| DEP-POC-003 | HYP-029 | REQ-044 | Synology | BLOCKED | Need NAS hardware/GPU/model | Local LLM meets quality/latency budget |

## PoC detail requirements

Every PoC file/README must include:

1. ID and hypothesis.
2. Linked requirements.
3. Target device/OS and exact version.
4. Preconditions and required permissions/entitlements.
5. Hardware, accounts, licences.
6. APIs/mechanisms used.
7. Minimal implementation.
8. Experiment procedure.
9. Expected result.
10. Success and failure criteria.
11. Negative/abuse scenarios.
12. Reproduction steps.
13. Actual result (or `BLOCKED` reason).
14. Evidence paths.
15. Limitations.
16. Impact on architecture/decision.

Detailed platform PoC specs live in:

- [`../poc/ios/README.md`](../poc/ios/README.md)
- [`../poc/windows/README.md`](../poc/windows/README.md)
- [`../poc/macos/README.md`](../poc/macos/README.md)
- [`../poc/smart-tv/README.md`](../poc/smart-tv/README.md)
- [`../poc/consoles/README.md`](../poc/consoles/README.md)
- [`../poc/network/README.md`](../poc/network/README.md)
- [`../poc/time-management/README.md`](../poc/time-management/README.md)
- [`../poc/education/README.md`](../poc/education/README.md)
- [`../poc/security/README.md`](../poc/security/README.md)
- [`../poc/deployment/README.md`](../poc/deployment/README.md)

## Status log

| Date | PoC | Change | Reason |
|---|---|---|---|
| 2026-11-30 | all platform PoCs | PLANNED → BLOCKED | No target hardware/signing/entitlement |
| 2026-11-30 | TIME/SEC/EDU/NET/DEP logic PoCs | PLANNED → READY | Runnable with local toolchain |
| 2026-11-30 | TIME-POC-001..005, SEC-POC-002, EDU-POC-001/002/004 | READY → PASSED (LOGIC-ONLY) | `research/poc/time-management/run_time_pocs.py` (18/18), `research/poc/education/run_edu_pocs.py` (13/13) |
| 2026-11-30 | WIN-POC-010 | → RUN 1 (9 PASS/3 FAIL/1 INFO), затем **REVIEWED: вердикты частично недействительны** | Независимое ревью `21-independent-review.md` §2 |
| 2026-11-30 | IOS-POC-010 | → BUILD VERIFIED / DEVICE NOT RUN | 3 блокирующих дефекта исправлены, устройство не запускалось |
| 2026-11-30 | **Phase 0** | **CLOSED — CONDITIONAL GO** | Решение владельца, `22-feasibility-decision.md` |

**Статусы не повышены.** Незавершённые платформенные эксперименты (WIN-POC-010 прогон 2, IOS-POC-010
на устройстве, MAC-POC-009, WEBOS-POC-001, сеть/деплой) не являются блокерами перехода к
проектированию: они перенесены в кандидаты Technical Enablers (`22` §6). Строки выше сохраняют
исходные статусы как исторический факт.

## PoC нативного управления (добавлены 2026-11-30 после ревью FND)

Статусы: `PREPARED` = код/инструкция готовы и проверены настолько, насколько позволяет среда без целевого
устройства; `BLOCKED` = требуется устройство/доступ; `PASSED` не присвоен ни одному.

| ID | Проверяет | Артефакт | Статус | Что уже проверено | Блокер |
|---|---|---|---|---|---|
| IOS-POC-010 | FamilyControls без MDM: Block → Grant → Expire | `research/poc/ios/TimeQuestProbe/` | REVIEWED / NOT RUN ON DEVICE | 3 блокирующих дефекта найдены и исправлены (пустые entitlements, неверный `NSExtensionPointIdentifier`, перевёрнутая логика аренды); `xcodebuild` **BUILD SUCCEEDED**, в `.appex` верный extension point; см. `21-independent-review.md` §7 | iPhone ребёнка, Apple Developer, entitlement на app и extension |
| IOS-POC-011 | MDM-резерв: `InstallProfile` → `RemoveProfile` → `InstallProfile` | раздел 2 в `26-device-management-proposal.md` | BLOCKED | API подтверждены по `apple/device-management` YAML | согласие на стирание iPhone (только при провале 010), APNs, NanoMDM |
| WIN-POC-010 | Точечное правило AppLocker Apply/Remove/Expire/Backup/Restore + закрытие запущенного приложения | `research/poc/windows/applocker/` | **RUN 1 REVIEWED, RUN 2 PENDING** | Прогон 1: 9 PASS / 3 FAIL / 1 INFO, но W1 ложноположителен (implicit deny), W8/W10 недействительны, REQ-020 не проверялся; исправлены Allow-база, W12/W14/W15/W16/W17/W18, добавлен `Invoke-TimeQuestExpiry.ps1`; XML-логика 14/14 на стабах; см. `21-independent-review.md` §2–§6 | Windows VM + прогон 2 (`run-vm-poc.sh tests/reboot/restore`) |
| MAC-POC-009 | Device Enrollment без ABM + (позже) `DeniedBinaries` | `research/poc/macos/README.md` | BLOCKED | документально подтверждено: supervision без ABM; профиль снимается администратором | MDM-сервер с TLS, macOS 27 для части B |
| WEBOS-POC-001 | Активное приложение, закрытие, удержание, devmode | `research/poc/smart-tv/` | PREPARED | синтаксис скрипта (`bash -n`), набор интерфейсов | телевизор, Developer Mode, IP |

Обновление статусов вносится только после реального прогона с артефактами в `poc-results/`.
