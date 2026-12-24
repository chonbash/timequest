# 17 — Hypothesis Register

**Status:** DRAFT / research in progress
**Date:** 2026-11-30
**Rule:** A hypothesis is not a fact. Each entry states what would falsify it and what decision it
can change. Statuses are updated only from evidence.

Status values: `OPEN`, `SUPPORTED` (documentation/evidence suggests true, not verified on device),
`VERIFIED` (real-device PoC), `PARTIAL`, `CONDITIONAL`, `REFUTED`, `UNKNOWN`, `BLOCKED`.

## P0 — Product viability

| ID | Hypothesis | Falsification criterion | Linked REQ / CAP | PoC | Status |
|---|---|---|---|---|---|
| HYP-001 | iOS can shield selected apps and web domains with Apple's Family Controls API. | No API/entitlement can apply a shield to selected tokens on a child device. | REQ-045/046; CAP-002/003 | IOS-POC-001 | SUPPORTED |
| HYP-002 | iOS can remove a shield programmatically under app/extension control. | Shield can only be removed by the user in Settings, not by the app. | REQ-018; CAP-007 | IOS-POC-002 | SUPPORTED |
| HYP-003 | iOS can re-apply a shield automatically at lease expiry without the child opening the app. | Expiry requires foreground app launch or parent action; scheduled callbacks are not reliable enough. | REQ-019/020; CAP-008/009 | IOS-POC-003/004 | CONDITIONAL (MDM не имеет таймера) |
| HYP-004 | iOS can change policy from a server without a guaranteed foreground app launch. | No supported background/push path reliably applies policy; child must open app. | REQ-006/018; CAP-006 | IOS-POC-005 | REFUTED (as stated) |
| HYP-005 | iOS app can be distributed to the family's devices for sustained use without public App Store release. | Lawful distribution path expires too quickly or is unavailable for family members. | REQ-090; CAP-022 | IOS-POC-009 | CONDITIONAL (Development ≠ Distribution) |
| HYP-006 | iOS app can obtain useful usage data for central accounting. | Apple's privacy model prevents export or only gives insufficient aggregates. | REQ-054; CAP-005 | IOS-POC-008 | REFUTED |
| HYP-007 | iOS child cannot trivially delete/disable/revoke the control without parent authorization. | Child can remove app or revoke authorization through normal UI in under a minute. | REQ-056/057/058; CAP-012/013 | IOS-POC-007 | SUPPORTED (family authorization, без MDM) |
| HYP-008 | Windows can enforce app and offline-game limits on a standard child account across the relevant editions. | Required mechanism needs admin/Enterprise or is bypassable by renaming/launching from another path. | REQ-047/048; CAP-002/004 | WIN-POC-001/005 | CONDITIONAL |
| HYP-009 | Windows can measure active entertainment use and stop it safely. | Only process uptime is measurable, or safe stop is impossible without data loss. | REQ-053/054; CAP-005 | WIN-POC-008 | CONDITIONAL |
| HYP-010 | Windows can apply centrally managed policy and expire it offline without indefinite unlock. | Policy requires cloud API or offline lease cannot be bounded. | REQ-019/022/023; CAP-006/009/010 | WIN-POC-002/003/006 | CONDITIONAL |
| HYP-011 | macOS can enforce app/web limits without MDM or unsupported mechanisms. | Only MDM/Endpoint Security entitlement can enforce; Screen Time API is unavailable natively. | REQ-049/050; CAP-002/003 | MAC-POC-001/002 | PARTIAL (supervised без ABM; блокировка приложений — 27+) |
| HYP-012 | Smart TV can be controlled programmatically per user/session via official APIs. | No official per-app/per-user/time API exists on the actual TV platform. | REQ-051/064; CAP-002/030/031 | TV-POC-001..006 | REFUTED (as stated) |
| HYP-013 | Gaming consoles can be automated via official APIs. | No official API can change limits or read usage; only the vendor app/UI works. | REQ-052; CAP-002/021 | CON-POC-001..006 | REFUTED |
| HYP-014 | A central wallet can be enforced across iOS/Windows/macOS with bounded offline leases. | Double-spend or indefinite unlock is unavoidable across a realistic offline window. | REQ-011..027; CAP-015/016/024/029 | TIME-POC-001..005 | PARTIAL (logic VERIFIED) |
| HYP-015 | Network-level control can be primary enforcement for entertainment. | DNS/firewall cannot distinguish educational vs entertainment use and is bypassed by VPN/mobile data. | REQ-065..069; CAP-002/003 | NET-POC-001..005 | REFUTED (as primary) |
| HYP-016 | Educational completion can be verified well enough to gate rewards. | Deterministic checks cannot cover the chosen subjects, and LLM judging is too unreliable/manipulable. | REQ-034..039; CAP-032 | EDU-POC-001..005 | PARTIAL |
| HYP-017 | A ready product can satisfy the full concept without a custom platform. | No product offers central wallet + educational reward + cross-platform enforcement + acceptable API. | REQ-011/017/021; CAP-015/021 | Market research | REFUTED |
| HYP-018 | The existing Synology/Nginx infrastructure can host the control plane acceptably. | Resource, availability, remote-access, or backup constraints make it unsuitable. | REQ-080..087; CAP-033/036 | DEP-POC-001..003 | CONDITIONAL |
| HYP-019 | A custom educational/control layer is necessary for the core value. | A bought product plus configuration delivers the same value at lower risk/cost. | All P0 | Market + options | SUPPORTED |
| HYP-020 | The child cannot trivially bypass control via mobile data, VPN, guest account, or another device. | A normal 12/15-year-old can bypass in minutes with everyday actions. | REQ-061..063; CAP-014/030 | SEC-POC-001..004 | CONDITIONAL |
| HYP-021 | Parent can remotely unlock in an emergency within a useful time. | No reliable remote path exists; unlock requires physical access. | REQ-030; CAP-026 | IOS-POC-005, WIN-POC-002 | PARTIAL |
| HYP-022 | Enforcement survives reboot and offline restart on target platforms. | Reboot clears policy or permits unrestricted use until app launch. | REQ-021; CAP-011 | IOS-POC-006, WIN-POC-007 | CONDITIONAL |

## P1 — Product coverage

| ID | Hypothesis | Falsification criterion | Linked REQ / CAP | PoC | Status |
|---|---|---|---|---|---|
| HYP-023 | macOS can be managed without MDM, using supported local mechanisms. | Only MDM/enterprise entitlements are viable. | REQ-049/050; CAP-002/022 | MAC-POC-001..008 | PARTIAL |
| HYP-024 | macOS third-party agents can enforce and report without excessive support cost. | Agent requires per-OS-version hacks or breaks on updates. | REQ-091; CAP-033 | MAC-POC-008 | UNKNOWN |
| HYP-025 | Shared TV/console user identity can be established reliably enough for fair accounting. | No reliable identity; only family/shared pool possible. | REQ-006; CAP-030 | TV-POC-005, CON-POC-005 | PARTIAL |
| HYP-026 | TV/console native parental controls can be combined with a manual parent-approved session. | Native controls cannot be changed without console/TV UI, making automation useless. | REQ-051/052; CAP-007/020 | TV/CON PoCs | PARTIAL |
| HYP-027 | Network control can be a useful secondary layer without blocking education/communication. | False positives or bypass make it net-negative. | REQ-065..069; CAP-018/019 | NET-POC-005 | CONDITIONAL |
| HYP-028 | A single parent can operate the system with acceptable daily effort. | Daily manual work exceeds a stated threshold (e.g. >5 minutes/day or multiple interventions). | REQ-018/029; CAP-033 | UX/ops research | UNKNOWN |

## P2 — Optimisation

| ID | Hypothesis | Falsification criterion | Linked REQ / CAP | PoC | Status |
|---|---|---|---|---|---|
| HYP-029 | Local LLM on the Synology can replace external API at acceptable quality/latency. | Hardware cannot run a sufficient model, or quality/cost is worse. | REQ-043/044; CAP-033/034 | DEP-POC-003 | UNKNOWN |
| HYP-030 | Voice/oral English adds enough value for its privacy/complexity cost. | Risk/complexity outweighs benefit for MVP. | REQ-040; CAP-032 | EDU-POC-005 | UNKNOWN |
| HYP-031 | Adaptive difficulty reduces "easy task farming". | Children still select trivial tasks or game the reward loop. | REQ-033/035; CAP-032 | EDU-POC-002 | PARTIAL |
| HYP-032 | A visible, explainable system is accepted by the children. | Children perceive it as unfair/surveillance and actively resist. | REQ-070; CAP-027 | UX research | UNKNOWN |

## Hypothesis priority review

The brief's provisional P0 list is accepted with one correction:

- **HYP-004 (remote policy without app launch)** is P0 only if the product requires parent-initiated
  changes to apply without any child action. The target scenario says the child activates extra time
  on the chosen device (step 6), so a child-initiated foreground action is acceptable for earning
  activation. Remote *revocation* and emergency unlock may still be P0. This distinction must be
  preserved; it changes whether an unreliable silent-push path is a blocker.
- **HYP-006 (iOS usage export)** is P0 for the central wallet only if consumption must be measured
  centrally. A device-local meter with signed periodic summaries may be sufficient. The PoC must
  test whether Apple's report API can provide enough data.
- **HYP-015 (network as primary)** is **not** accepted as P0; the brief explicitly warns against it.
  It is tested as secondary/defence-in-depth.

## Status update log

| Date | Hypothesis | Change | Evidence |
|---|---|---|---|
| 2026-11-30 | all | created as OPEN | this register |
| 2026-11-30 | HYP-001/002/007 | OPEN → SUPPORTED | Apple Family Controls docs; anti-deletion verified verbatim (EVD-1103) |
| 2026-11-30 | HYP-003/005/022 | OPEN → CONDITIONAL | Device-use-gated callbacks, entitlement+Ad Hoc, reboot persistence undocumented |
| 2026-11-30 | HYP-004/006 | OPEN → REFUTED | No server-side write; report extension cannot export (05-ios-feasibility) |
| 2026-11-30 | HYP-008/009/010 | OPEN → CONDITIONAL | Edition conflicts, AppLocker bypass ladder, offline UNKNOWN (06/06b) |
| 2026-11-30 | HYP-011/023/024 | OPEN → PARTIAL/UNKNOWN | Screen Time exists on macOS but no API; Catalyst unproven (07) |
| 2026-11-30 | HYP-012/013 | OPEN → REFUTED | No official per-user/time API on TV or consoles (08/09) |
| 2026-11-30 | HYP-014 | OPEN → PARTIAL | Wallet invariants VERIFIED in logic; device enforcement partial |
| 2026-11-30 | HYP-015 | OPEN → REFUTED as primary | DNS cannot distinguish content; secondary only (10) |
| 2026-11-30 | HYP-016 | OPEN → PARTIAL | Deterministic subjects VERIFIED; open answers not |
| 2026-11-30 | HYP-017/019 | OPEN → REFUTED/SUPPORTED | No product covers the concept; custom layer justified (04) |
| 2026-11-30 | HYP-020/021/025/026 | OPEN → CONDITIONAL/PARTIAL | Bypass and identity limits per platform (08/09/13) |
| 2026-11-30 | HYP-003 | уточнён | MDM не имеет расписаний; локальное истечение — только Screen Time `DeviceActivitySchedule` (EVD-1209) |
| 2026-11-30 | HYP-007 | усилен | Неудаляемый MDM-профиль на supervised-устройстве + анти-удаление авторизованного приложения (EVD-1213, 1103) |
| 2026-11-30 | HYP-011 | уточнён повторно | Supervision на macOS 11+ достигается Device Enrollment **без ABM**; блокировка приложений появляется только в 27 (`DeniedBinaries`) (EVD-1302) |
| 2026-11-30 | HYP-005 | уточнён | Разделены Development- и Distribution-entitlement: для PoC достаточно Development, для эксплуатации нужен Distribution |
| 2026-11-30 | HYP-003 | без изменений | 15-минутный минимум `DeviceActivitySchedule` не подтверждён документацией; проверяется кнопкой «Проверить минимальный интервал» |
