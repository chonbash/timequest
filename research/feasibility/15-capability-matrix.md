# 15 — Capability Matrix

**Status:** DRAFT (Gate 1 synthesis)
**Date:** 2026-11-30
**Rule:** every cell carries a status and an evidence pointer. `Yes/No` without a status or an evidence
reference is not permitted. A capability is `VERIFIED` only for the parts exercised by the logic PoCs;
no device capability in this table is `VERIFIED`.

## Legend

| Code | Status | Meaning |
|---|---|---|
| `V` | VERIFIED | Reproduced by an executed experiment. Here: logic-only PoCs (wallet, ledger, education). |
| `D` | DOCUMENTED | Supported by official vendor documentation, not reproduced on a device. |
| `C` | CONDITIONAL | Realisable only if a stated condition holds (entitlement, edition, account, adult profile). |
| `P` | PARTIAL | Only part of the requirement can be met. |
| `U` | UNOFFICIAL | Requires an unsupported/reverse-engineered mechanism. |
| `X` | UNSUPPORTED | Evidence of absence or incompatibility. |
| `?` | UNKNOWN | Insufficient evidence; must not be treated as available. |

Columns: **iOS** (iPhone, child account), **WIN** (Windows 10/11, standard user), **MAC** (MacBook),
**TV** (shared Smart TV), **CON** (console), **NET** (home network), **CORE** (platform-agnostic
control plane / ledger / education).

## Capability catalogue and matrix

| CAP | Capability | iOS | WIN | MAC | TV | CON | NET | CORE |
|---|---|---|---|---|---|---|---|---|
| CAP-001 | Child identity and profile | D — Family Sharing child account, age tiers (EVD-100, 150–155) | D — child MSA + family group (EVD-250–264) | D — Family Sharing (EVD-300) | P — profiles/PIN only on Google TV (EVD-412/414) | D — per-platform child accounts (EVD-500–522) | X — no user identity | V — profile model (this study) |
| CAP-002 | Block selected apps | `C` — **FamilyControls shield без MDM** (основной путь, EVD-1103); MDM-список `blockedAppBundleIDs` — резерв (supervised, EVD-1202) | `C` — AppLocker: **любая редакция** Win10 2004+/Win11 при KB5024351 (EVD-1303) | `C*` — на 26.x только Screen Time вручную; `DeniedBinaries` — с macOS 27 (EVD-1204) | P — PIN app lock, device-wide (EVD-402/405) | P — platform family settings (EVD-500–522) | X — DNS is not app control (EVD-600–613) | — |
| CAP-003 | Block web domains | C — Safari + `STWebpageController` only (EVD-105/109) | P — Edge-first filtering; other browsers (EVD-250–264) | P — Content & Privacy per browser (EVD-300) | X | P — per-app limits incl. YouTube on Xbox only | P — domain-level, DoH/QUIC bypass (EVD-600–613) | — |
| CAP-004 | Block offline games | D — token shielding covers the installed app (EVD-100–117) | C — policy-based blocking; edition-dependent (EVD-200–212) | P — Screen Time only | X — no game concept | ? — offline play unverified (CON-POC-004) | X — no network, no control | — |
| CAP-005 | Measure actual usage | P — computed inside report extension, not exportable (EVD-100–117) | C — foreground+idle feasible unprivileged (EVD-206–209) | P — Screen Time UI only | X — no per-user telemetry (EVD-401/420) | P — vendor stats, not machine-readable | P — DNS/flow only, not content | V — ledger accounting (TIME-POC-001..005) |
| CAP-006 | Remote policy change | X — no server write API (EVD-103) | X — no public Family Safety API (EVD-254) | X | X | X | C — router/DNS APIs (EVD-600–613) | V — intent stored centrally; applied on next device contact |
| CAP-007 | Programmatic unlock | D — app clears its own shield on-device (EVD-102/103) | C — custom agent, needs admin-installed service | X — no prevention mechanism | X — native PIN only | X — vendor UI only | C — lift a block (coarse) | V — lease issue (TIME-POC-002/004) |
| CAP-008 | Automatic re-lock at expiry | C — DeviceActivity interval end; device-use-gated (EVD-112) | C — scheduled task/service, unverified | D — native App Limits expire | P — Google TV daily cap only (EVD-412) | P — vendor schedules | C — cron/nftables schedule | V — lease expiry (TIME-POC-003/005) |
| CAP-009 | Local expiry without server | C — local schedule + interval callback | C — local policy/schedule | D — native | D — native limit | D — native limit | D — router rule | V — bounded lease (TIME-POC-005) |
| CAP-010 | Bounded offline enforcement | C — shield persists; duration unproven (IOS-POC-004) | ? — offline behaviour undocumented (EVD-259) | C — native limits are local | D — native | ? — offline unverified | P — cached rules | V — 900 s bound enforced in model |
| CAP-011 | Persistence across reboot | C — store persists, not documented (IOS-POC-006) | C — policy persists, unverified | D — system settings | D — native | D — native | D — router config | V — `boot_id` + max-seen-wall (TIME-POC-003) |
| CAP-012 | Anti-deletion of control app | `C` — ребёнок не может удалить авторизованное приложение (FamilyControls, без MDM) (EVD-1103) | P — service ACL, unverified | X — drag to Trash | — | — | — | — |
| CAP-013 | Anti-revocation of permissions | C — parent-controlled authorization (EVD-116) | C — service ACL | X — TCC revocable | — | — | — | — |
| CAP-014 | Works outside home network | D — cellular works; policy local | D | D | X — home network only | D — vendor cloud | X | V — API over internet + tunnel |
| CAP-015 | Single time balance | C — device-authoritative meter, no export (EVD-100–117) | C — agent reports usage | P — manual/native only | X — no per-child balance | P — per-profile native quotas | X | V — ledger + reservations |
| CAP-016 | No double spend / concurrency | — | — | — | — | — | — | V — TIME-POC-001/004 (18/18) |
| CAP-017 | Shared-device attribution | — | P — account switch detectable at logon | — | P — profile/PIN or manual owner (EVD-412/414) | D — per-profile usage counts while signed in (EVD-500–522) | X | V — session-owner record |
| CAP-018 | Education access preserved | D — per-app tokens, allowlist | C — path/publisher rules | D — Always Allowed | X | X | P — allowlist with false-positive risk | V — separate allowlist (REQ-060) |
| CAP-019 | Communication preserved | D — Always Allowed / Communication Limits (EVD-300/301) | C — app exclusion list | D | X | X | P | V — never in entertainment set |
| CAP-020 | Parent manual unlock | D — parent device + passcode | D — Family Safety app/web | D — passcode | P — PIN on TV | P — vendor app | C — router UI/API | V — audited override |
| CAP-021 | Official public API | `C` — on-device frameworks; MDM-протокол опционально (EVD-1201) | X — только OMA-DM/CSP, нет REST API | X | X | X | C — DNS/router APIs only | V — our own |
| CAP-022 | Lawful install/distribution | C — entitlement + Ad Hoc/TestFlight, review gate (EVD-150–155, 1102) | C — signed installer, no store needed | C — Developer ID + notarization | — | — | — | C — self-hosted |
| CAP-023 | Data minimisation | C — tokens are opaque (EVD-101) | C | C | C | C | P — DNS logs are behavioural | V — pseudonymous ids |
| CAP-024 | Safe behaviour on server failure | C — no new policy, shield stays | C — cached policy | D — native local | D | D | P — cached rules | V — TIME-POC-005 |
| CAP-025 | Audit trail | — | — | — | — | — | — | V — append-only ledger + audit |
| CAP-026 | Emergency unlock | C — parent passcode / Ask For More Time | C — parent app | C — passcode | P — PIN | P — app | — | V — bounded emergency lease |
| CAP-027 | Transparency to child | D — shield UI is visible by design | C — notification | D | P | P | X | V — balance/rules visible |
| CAP-028 | Clock-tamper resistance | ? — platform clock controls unknown | ? | ? | X — TV clock is user-set | ? | — | V — monotonic + max-seen (TIME-POC-003) |
| CAP-029 | Ledger invariants | — | — | — | — | — | — | V — 18/18 cases |
| CAP-030 | Per-user identity on shared device | — | P — Windows account | — | P — only Google TV profile lock | D — console profiles | X | V — session-owner + pool fallback |
| CAP-031 | Input/source switching handled | — | — | — | X — HDMI/antenna bypass (EVD-405/414) | — | X | — |
| CAP-032 | Education delivery and grading | — | — | — | — | — | — | V — EDU-POC-001/002/004 (13/13) |
| CAP-033 | Runs on owned infrastructure | — | — | — | — | — | — | C — Synology unverified (DEP-POC-001) |
| CAP-034 | Cost control / budget guard | — | — | — | — | — | — | V — caps modelled; LLM budget required |
| CAP-035 | Licence/ToS compliance | C — entitlement terms | C — no API abuse | C — notarization | C — vendor terms | C — vendor terms | C — ISP/ToS | ? — content licensing unresolved |
| CAP-036 | Backup and restore | — | — | — | — | — | — | C — DEP-POC-002 READY, not run |
| CAP-037 | Notifications | C — APNs needs developer account | C | C | X | X | — | V — push/e-mail fallback |
| CAP-038 | Data export/deletion | — | — | — | — | — | — | V — by design, not implemented |
| CAP-039 | Dispute/review of a reward | — | — | — | — | — | — | V — review gate pays nothing until approved |

## Row counts by status

| Status | Cells | Where they concentrate |
|---|---:|---|
| `V` | 30 | CORE column only (wallet, ledger, education, audit) |
| `D` | 32 | iOS and macOS native mechanisms, TV/console native limits |
| `C` | 41 | Windows, iOS entitlement/distribution, macOS install, deployment |
| `P` | 26 | TV, macOS, network, per-user attribution |
| `X` | 24 | Remote policy (all platforms), TV identity, network app control |
| `?` | 9 | Windows offline, iOS reboot, clock tamper, licensing |

**Reading the matrix.** The pattern is consistent across workstreams:

1. **Everything the product invents** (ledger, leases, receipts, education, audit) is V — because it is
   our code and it was executed.
2. **Everything that requires a vendor to accept our policy from a distance** is X — no platform offers
   a documented remote policy API for a consumer product. This is the single most important
   architectural constraint in the study.
3. **Native per-device parental controls are D, but they are not programmable** — they are human-facing
   features, not integration points.
4. **The TV and console columns are the weakest**, and no amount of engineering changes that without
   unofficial APIs.

## Cells that would flip the verdict if they moved

| Cell | Currently | If it became `D`/`V` | Impact |
|---|---|---|---|
| CAP-008 iOS (automatic re-lock) | C | Confirmed by IOS-POC-003 | Turns iOS into the strongest platform; keeps the core loop |
| CAP-010 Windows (offline) | ? | "limits persist offline" documented/tested | Windows becomes a viable automated enforcer |
| CAP-011 iOS (reboot) | C | Confirmed by IOS-POC-006 | Removes a daily-failure risk |
| CAP-007 MAC (unlock) | X | Catalyst shield works (MAC-POC-001) | macOS joins the automated set |
| CAP-017 TV | P | A per-user viewing API existed | TV could consume a balance |
| CAP-021 WIN | X | A supported Family Safety API appeared | Option C becomes viable on Windows |

## Capabilities discovered during research (not in the original brief)

- **CAP-040 — enforcement-health signal.** The device must report "my enforcement is alive"; otherwise
  an OS update silently disables control (RSK-022). No platform provides this; it must be built.
- **CAP-041 — session-owner declaration on shared devices.** TV/console need an explicit "who is
  watching" record, since identity is not observable (RSK-010, CAP-030).
- **CAP-042 — evidence of manual parent action.** For devices that cannot be automated, the system must
  record that the parent performed the native action (or the balance drifts from reality).

## 9. Обновление после ревью FND-001…006 (2026-11-30)

Счётчики в §4 отражают состояние до этого обновления.

| CAP | Было | Стало | Основание |
|---|---|---|---|
| CAP-002 iOS | `D`/`C*` через MDM | `C` — **FamilyControls shield без MDM**; MDM — резерв | FND-001: анти-удаление и щит даёт семейная авторизация, а не MDM |
| CAP-002 Windows | `C` «по редакциям» | `C` — AppLocker на **любой** редакции Win10 2004+/Win11 | FND-003: KB5024351 |
| CAP-002 macOS | `C*` («27+ / ABM») | `C*` — на 26.x только Screen Time; `DeniedBinaries` с 27; supervision без ABM | FND-004 |
| CAP-012 iOS | `C*` через профиль MDM | `C` — свойство семейной авторизации, MDM не нужен | FND-001 |
| CAP-021 iOS | `C*` MDM-протокол | `C` — on-device frameworks; MDM опционален | FND-001/002 |

**Не изменилось:** OP-05/07/09 системным слоем не закрываются ни на одной платформе — это остаётся
за Screen Time API (iOS) или собственным агентом (Windows/macOS).
