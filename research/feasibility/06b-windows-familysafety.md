# 06b — Microsoft Family Safety as an enforcement back-end (Windows)

**Workstream:** C (Windows) — sub-report
**Date:** 2026-11-30
**Status:** desk research only; no Windows device attached
**Researcher role:** independent feasibility researcher
**Scope:** Can Microsoft Family Safety (FS) enforce TimeQuest's Windows requirements, and can it be driven programmatically?

---

## 1. Executive verdict

| # | Question | Status | Confidence | Answer |
|---|---|---|---|---|
| 1 | Screen-time schedule / total device time on Windows | DOCUMENTED | High | Yes — schedule + daily allowance per device platform (Windows/Xbox/Android), set in app or `account.microsoft.com/family`. Time is counted while the account is **signed in**, including idle time. |
| 2 | Per-app / per-game limits | PARTIAL | High | Yes for apps FS has *detected*; discovery is activity-driven, so desktop `.exe` games (Steam, Epic, CurseForge launchers) frequently do not appear in the list and cannot be limited. Renamed executables are not recognised. |
| 3 | Edge web filtering | DOCUMENTED | High | Edge-only. "Time limits do not work on websites" (official). Other browsers are unaffected. |
| 4 | Purchases / spending | DOCUMENTED | Medium | Store purchases and allowance via child request approval; not a general payment control. |
| 5 | Limits persist **offline** | UNKNOWN (no official statement) | Low | No primary Microsoft doc states offline behaviour. Support-forum/Q&A answers (non-official) say enforcement depends on cloud connectivity and that there is **no supported offline unlock**. Treat offline as *unenforced* until tested. |
| 6 | Public API | **UNSUPPORTED** | High | No public API. |
| 7 | Remote "more time" grant | DOCUMENTED | Medium | Yes: child "Ask for more time" at lock screen; parent approves in app/web. Ad-hoc "give extra time today" also exists. Automatable only via unofficial endpoints. |
| 8 | Local (non-MSA) Windows account | UNSUPPORTED | High | FS binds to the signed-in Microsoft account; a local account is not monitored or limited. |
| 9 | Region incl. Russia | CONDITIONAL | Low | RU marketing page exists but footnotes "mobile apps not available in all countries"; iOS app storefront unavailable in RU per third-party monitor. Core scheduling is account-based, not region-gated in docs. |

**API statement:** *There is no documented public API for Microsoft Family Safety.* The service syncs settings from Microsoft's cloud to the device (an internal mechanism); that is not a third-party API. Microsoft Graph exposes `parentalControlSettings`, but that is **app-consent metadata** (minor age-gating for an Entra application), not family screen-time control. Community projects (ludufre/ms-family-safety, HAFamilySafety) call reverse-engineered `/v1`–`/v4` endpoints with the client ID lifted from the Android app — UNOFFICIAL, undocumented, ToS-risky, and broken for `win32:` app IDs.

---

## 2. Mechanism map

| Mechanism | What it does | What it does not do |
|---|---|---|
| Device schedule / daily allowance | Locks the child session at the boundary; counts signed-in time | Pause when idle; count only foreground app use |
| App & game limits | Per-app daily budget + allowed hours; full block | Reliably cover unpackaged/renamed `.exe`; cover apps not yet seen in activity |
| Edge filtering | Blocks sites/categories in Edge, per-child | Apply to Chrome/Firefox/embedded WebView |
| Purchase approval | Child request → parent approve | Enforce spending caps outside Store |
| Activity reporting | Web search/app/game usage | Real-time enforcement signal for third-party systems |
| Parent override / lock | Remote lock of device platform | API for third parties |

## 3. Account and platform requirements

- Child must have a **Microsoft account**, be in the **family group**, and be a **standard user** on the PC.
- A local Windows account is not covered (Microsoft support answer and FS troubleshooting guidance: "If it shows a local account, Family Safety will not be able to monitor or enforce limits").
- Parent acts remotely via `account.microsoft.com/family`, the FS mobile app (iOS/Android), or the FS app for Windows.
- Children aged 13+ (US; varies by region) can **opt out of activity reporting**, which removes the parent's usage view and weakens enforcement confidence.
- Russia: statutory parental-consent age is 14. RU product page live; mobile app availability restricted.
- **Windows FS app deprecation:** a Microsoft servicing note (Nov 2026) states the Family Safety app for Windows is being deprecated and removed from Windows in a future version; management moves to the mobile app and web portal. Page body was not retrievable (403/redirect); snippet only.

## 4. Bypass surface (concrete)

| Bypass | Does FS stop it? |
|---|---|
| Child creates/uses a local admin account, or a second local account | No — limits are MSA-bound; guest/local accounts are outside the family group |
| Signs out of Edge profile (documented workaround for blocked browsing) | No — Edge filtering is profile-bound |
| Uses Chrome/Firefox/portable browser | No |
| Plays offline (no network) | Reported no; officially UNKNOWN |
| Renames/moves the game executable, or installs outside Store | No — app not recognised |
| Runs a game through a launcher (Steam/Epic) not listed in App limits | No |
| Turns off / disables `WpcMonSvc` (e.g. via VPN or admin tooling) | No — service can be stopped |
| Changes system clock/time zone | Partially — skews reporting and can break sync; not a clean bypass |
| Child is administrator on the PC | No — FS guidance explicitly says demote to standard user |

## 5. PoC status

All PoCs **BLOCKED** — no Windows hardware on the research workstation, and no parent/child MSA pair available. No PoC was run; nothing here is `VERIFIED`.

| ID | Hypothesis | Status |
|---|---|---|
| WIN-POC-06b-1 | Per-app limit holds for a Steam-installed `.exe` game | BLOCKED (no device) |
| WIN-POC-06b-2 | Time limit is enforced with network disabled | BLOCKED (no device) |
| WIN-POC-06b-3 | Unofficial API can create/read a schedule for a child | BLOCKED (no child account; ToS risk) |

## 6. Requirement answers

| REQ area | Answer |
|---|---|
| Hard block at time boundary on Windows | DOCUMENTED via schedule; relies on cloud sync and signed-in session |
| Per-game budgets for Steam/desktop titles | PARTIAL/UNSUPPORTED in practice |
| Remote grant of extra time | DOCUMENTED (approve request; add time today) |
| Programmatic read/write of settings | UNSUPPORTED (no public API) |
| Tamper resistance (standard user) | CONDITIONAL — fails against local accounts, other browsers, offline, service tampering |
| Cross-platform unified policy | Windows + Xbox + Android only; no macOS/iOS/Smart TV |

## 7. Evidence register

| ID | Source | Claim | Status |
|---|---|---|---|
| EVD-250 | support.microsoft.com/en-us/family-safety/set-app-and-game-limits | App/game limits exist for Windows/Xbox/Android; "Time limits do not work on websites"; "Block related websites" | DOCUMENTED |
| EVD-251 | support.microsoft.com/en-us/family-safety/troubleshooting-microsoft-family-safety | Limits only for accounts in the family group; must be standard user; 13+ opt-out of activity reporting; idle time counted | DOCUMENTED |
| EVD-252 | support.microsoft.com/en-us/family-safety/set-screen-time-limits-across-devices (snippet) | Schedules per platform, adjustable "allowing more time" | DOCUMENTED |
| EVD-253 | support.microsoft.com/en-us/servicing/os/windows/docs/2026/11/microsoft-family-safety-app-for-windows-deprecation (snippet; body 403) | Windows FS app deprecated, to be removed from Windows | PARTIAL |
| EVD-254 | learn.microsoft.com Q&A 2647528 "Is there a Family Safety API?" | FS team developer: "currently there is no public API for Family Safety" | DOCUMENTED |
| EVD-255 | learn.microsoft.com/graph parentalControlSettings (v1.0 + beta) | Graph parental controls = app consent gating, not family screen time | DOCUMENTED |
| EVD-256 | github.com/ludufre/ms-family-safety (+ docs/library.md) | Unofficial reverse-engineered endpoints: `/v2/roster`, `/v4/devicelimits/schedules`, `/v1/devicelimits/{id}/overrides`, `/v3/appLimits/policies`, pendingRequests approve/deny | UNOFFICIAL |
| EVD-257 | github.com/noiwid/HAFamilySafety issue #54 | `win32:` app IDs fail for block/limit; Store `appx:`/`x:` IDs work — desktop games (Steam, CurseForge, Lunar) unmanageable | UNOFFICIAL |
| EVD-258 | learn.microsoft.com Q&A 3864263 / 3313035 | Epic launcher, Kerbal not listed in App & game limits; renamed executables unrecognised; local account not enforced | DOCUMENTED (community Q&A) |
| EVD-259 | learn.microsoft.com Q&A 5170863 | "FS uses internet connectivity to enforce screen time limits… if not connected, limits may not be enforced" | PARTIAL (advisor answer, not official doc) |
| EVD-260 | learn.microsoft.com Q&A 5744664 | No supported local/offline unlock; documented Sign out of Edge / use unrestricted account workarounds | PARTIAL |
| EVD-261 | learn.microsoft.com Q&A 6033756, 5557741 | "Ask for more time" at lock screen; parent approves; "Screen time today" ad-hoc extension | DOCUMENTED |
| EVD-262 | support.microsoft.com list of statutory age limits | Russia: parental management required under 14 | DOCUMENTED |
| EVD-263 | applecensorship.com App Store monitor | FS app unavailable in RU/BY/CN storefronts (third-party, not Microsoft) | PARTIAL / Low |
| EVD-264 | microsoft.com/ru-ru/microsoft-365/family-safety | RU page live; footnote "mobile apps not available in all countries" | PARTIAL (marketing) |

## 8. Limitations / UNKNOWNs

- **Offline enforcement:** no official Microsoft statement located. The only statements are forum/advisor answers. Must be tested on a real device before any decision relies on it. Marked UNKNOWN, leaning "not enforced".
- Whether FS can list a given `.exe` appears to depend on telemetry-based app discovery; no documented inclusion criteria.
- Windows app deprecation means the local management surface may shrink; effect on enforcement engine (`WpcMonSvc`) undocumented.
- RU availability of the *service* (vs the mobile app) not confirmed by a primary source.
- No information on rate limits or stability of the unofficial endpoints; not evaluated for legality/ToS.

## 9. Implications for build/buy/integrate — Option C

Option C (our platform driving Family Safety as the Windows enforcement engine) is **not viable as designed**:

1. **No public API.** There is no supported read/write path; every programmatic route is reverse-engineered, version-fragile, and outside Microsoft's terms. A product cannot ship on it.
2. **Enforcement is weakest exactly where the product needs it** — desktop/Steam games, offline use, non-Edge browsers, and any local account.
3. **Account model is a hard dependency** — child MSA, family group, standard user, cloud connectivity. This is a parental-controls product, not a controllable policy engine.
4. **Direction of travel is negative** — the Windows FS app is being removed, and the documented "workarounds" (sign out of Edge, use an unrestricted account) show Microsoft treating FS as advisory rather than tamper-resistant.

What remains usable: FS as an *optional companion* — a parent who already uses it keeps it, and TimeQuest reads nothing from it, or at most surfaces "your Family Safety limits are separate". Any integration deeper than that implies owning the enforcement layer ourselves (see 06-windows-feasibility for the OS-level mechanisms).

## 10. What would change this verdict

- A published Microsoft Graph or partner API for family screen time (none exists as of 2026-11-30).
- A Microsoft statement that limits are cached and enforced offline for N days.
- Evidence that `win32:` apps can be limited through the supported UI on current Windows 11 builds.
- Reversal of the Windows FS app deprecation with a documented local management interface.
