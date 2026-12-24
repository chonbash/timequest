# 06 — Windows Enforcement Feasibility

**Workstream:** C (Windows) · **Status:** DRAFT — documentary only, no Windows host
**Date:** 2026-11-30 · **Scope:** enforcement mechanisms for a child *standard user* on a home
Windows PC where the parent holds the admin account. **Unknowns:** Windows edition (Home vs Pro is
decisive), version/build, Microsoft-account vs local account.
**Evidence range:** EVD-200…EVD-249. All WIN-POC-001…009 are `BLOCKED` (no Windows host attached).

## 1. Executive verdict

| Question | Status | Conf | Answer |
|---|---|---|---|
| Can selected `.exe` be blocked for a standard user without admin-per-launch? | `CONDITIONAL` | Medium | Yes via AppLocker/WDAC policy, but the edition/version branch decides the deployment path, and Home has no GP editor. |
| AppLocker on Home edition? | `CONDITIONAL` | Low | Docs say policies are enforced on all editions from Win10 2004 (KB5024351) and all Win11; community reports say Home/Pro enforcement silently does nothing. **Unresolved conflict — must be PoC-tested.** |
| WDAC / App Control for Business on Home? | `UNSUPPORTED` | High | Documented editions: Pro, Enterprise, Pro Education/SE, Education. Home is absent. |
| Family Safety per-app limits on Windows | `DOCUMENTED` | Medium | Per-app/game limits exist across Windows/Xbox/Android; no API, no local enforcement control, cloud-sync dependent. |
| Can a child standard user stop/uninstall our agent? | `CONDITIONAL` | Medium | Not via normal UI if the service is SYSTEM-owned with admin-only SCM DACL; but uninstall, `%LOCALAPPDATA%` writes and reboot-time tricks remain. Not verified. |
| Measure *active* use (not uptime) from a user-level agent | `DOCUMENTED` | High | `GetForegroundWindow` + `GetLastInputInfo` work unprivileged per session; ETW kernel-process needs elevation. |
| Safe stop of a running game | `PARTIAL` | Medium | `WM_CLOSE` is a request the app may ignore (and UIPI constrains cross-integrity posts); `TerminateProcess` is unconditional and may corrupt state. No graceful-kill guarantee. |
| Policy survives reboot/offline | `CONDITIONAL` | Medium | AppLocker/registry policy is on-disk and survives reboot; expiry needs a local timer (service + scheduled task). Offline semantics unverified. |

## 2. Mechanism map

| Mechanism | What it can do | Limits |
|---|---|---|
| **AppLocker** (AppID service + `appid.sys`) | Deny/allow `.exe`, `.msi`, scripts, packaged apps, DLLs per user or group. Deny rule on a specific publisher/hash/path blocks the standard user while admin is exempt. | Requires AppID service running; policy provisioning needs GP (not on Home), MDM/CSP, or PowerShell `Set-AppLockerPolicy` (cmdlets absent on Home per EVD-201). |
| **App Control for Business (WDAC)** | Kernel-mode code-integrity policy, strongest tamper resistance; per-user targeting is weak (machine-wide), suited to signed allowlists. | Not on Home (EVD-202); policy must be signed to resist local removal; heavy operational cost for a home PC. |
| **Family Safety app** | Per-app and per-device time limits, schedules, block app; parent grants extra time remotely. | Cloud/Microsoft-account bound; no documented local API or policy object we can read/write; behaviour offline is Microsoft-controlled and undocumented (see workstream D, EVD-250+). |
| **Windows service (SYSTEM) + per-user agent** | Service owns policy file, timer, enforcement; agent does foreground/input sampling and UI. | Unprivileged child cannot stop an admin-installed service *via normal UI*; deletion/uninstall and registry per-user hives are still reachable. |
| **Local GPO / registry policy** | `Software\Policies\Microsoft\Windows\System` etc. persist on disk and apply at logon. | `gpedit.msc` and most policy ADMX are Pro+/Enterprise; Home has no editor. Requires admin to write HKLM. |
| **Scheduled task** | Re-apply/verify policy at logon, watchdog restart of agent, expiry check without network. | Must be created by admin/SYSTEM; standard user cannot modify it, but can see it. |
| **WFP / firewall** | Cut network for the child's session or an app path. | Not app control; offline games unaffected; child with admin can change it, standard user cannot. |

## 3. Rule-condition bypass characteristics (AppLocker)

| Condition | Survives rename | Survives copy to new path | Survives app update | Notes |
|---|---|---|---|---|
| Path | Yes (path unchanged) | **No** — new location escapes the rule | Yes | Broad directory rules also catch subdirectories (EVD-204). |
| File hash | Yes | Yes | **No** — hash is per-version | Rule must be reissued on every game patch (EVD-204). |
| Publisher | Yes | Yes | Yes, if rule is set at publisher (not version) level | Requires a signed binary or an internal certificate (EVD-204). |

Practical consequence: a path rule is the easiest to deploy and the easiest to bypass (copy the
folder, or launch from a user-writable copy). A publisher rule is the most durable for AAA games
(they are signed) but some indie/Steam titles and launchers are unsigned. Hash rules need a policy
update per patch — unacceptable for a live game library unless the update is automatic.

## 4. Custom agent: what a standard user can actually do

| Action | Possible without admin? | Why / what stops it |
|---|---|---|
| Stop the SYSTEM service via `services.msc` / `sc stop` | No (expected) | SCM checks `SERVICE_STOP` on the service DACL; default install grants it to admins/SYSTEM only. *Not yet verified — WIN-POC-009.* |
| Kill the agent process in Task Manager | No for a SYSTEM-owned process | `PROCESS_TERMINATE` denied to a standard user on a higher-privilege process. Per-user agent running as the child *is* killable — that is why the service must be authoritative. |
| Uninstall the product | **Yes, if** it is a per-user (MSIX/`%LOCALAPPDATA%`) install and the child owns the user hive | Per-machine MSI installs need admin; that is the reason to ship an admin-installed MSI, not a user-scoped installer. |
| Edit `HKLM` policy keys | No | Standard users have read-only HKLM. |
| Edit `HKCU` keys used by the agent | **Yes** | Never store the allowlist, timers or lease state in HKCU. |
| Disable the scheduled task | No (if created by SYSTEM) | Task DACL, same model as services. |
| Boot into Safe Mode / another admin account | Requires admin password | Out of scope: physical access is not a software problem. |
| Tamper Protection (Defender) | n/a | Defends Defender settings, not third-party services; do not claim it as agent protection. |

Residual risk: a determined child with a second admin account, a bootable USB, or a Windows
reinstall defeats any user-mode agent. That is an accepted, documented limit, not a bug.

## 5. Measuring active use vs process uptime

| Signal | Level needed | Granularity | Verdict |
|---|---|---|---|
| `GetForegroundWindow` (EVD-208) | user | window handle → PID via `GetWindowThreadProcessId` | Usable: gives "this process is foreground" per sampling tick. Polling 1–5 s is enough for minute accounting. |
| `GetLastInputInfo` (EVD-209) | user | idle time, **session-specific only**, tick count may go backwards | Usable combined with foreground: foreground + idle < N minutes ⇒ active. Cannot see other sessions. |
| `SHQueryUserNotificationState` (EVD-210) | user | `QUNS_RUNNING_D3D_FULL_SCREEN`, `QUNS_BUSY`, `QUNS_PRESENTATION_MODE`, `QUNS_ACCEPTS_NOTIFICATIONS` | Usable to distinguish real fullscreen games from a window in the background; also tells us when *not* to pop UI. |
| ETW `Microsoft-Windows-Kernel-Process` | elevated | process start/stop, image load | Not needed for time accounting; useful for a tamper audit trail from the SYSTEM service. |
| Process CPU/uptime | user | — | **Not** a use signal: launchers, updaters and minimized games inflate it. |

Accounting rule implied: charge time only when `foregroundPID ∈ allowlist` **and** last input < idle
threshold. This satisfies REQ-054's "foreground/active, not uptime" requirement at the design level;
accuracy is unproven without a device.

## 6. Safe stop

| Approach | Mechanism | Data-loss risk |
|---|---|---|
| Ask the app to close | `PostMessage(hwnd, WM_CLOSE, 0, 0)` (EVD-212) | Lowest. App may show a save dialog, may ignore, may stay open — no guarantee it exits. UIPI: a lower-integrity sender cannot post to a higher-integrity window, so post from the same integrity level or from SYSTEM. |
| Force terminate | `TerminateProcess` (EVD-211) | Highest. "Unconditionally cause a process to exit"; DLL global state may be compromised; unsaved progress lost. Should be audited and last-resort (REQ-053). |
| Suspend | `NtSuspendProcess` | `UNSUPPORTED` — undocumented, no compatibility guarantee, leaves the process holding GPU/audio and network; not acceptable in a shipped product. |
| Block at launch | AppLocker deny / agent pre-launch hook | **Least destructive overall**: nothing is running, nothing is lost. Preferred enforcement for REQ-047/048. |
| Revoke network | WFP/firewall rule | Only affects online games; causes its own "disconnect" failure state; not enforcement. |
| Log off the session | `ExitWindowsEx(EWX_LOGOFF)` | Destructive to *all* apps in the session, not just the game. Acceptable only at hard-stop boundary, with a warning. |

Ranking for the product: block at launch → warn with countdown → `WM_CLOSE` → session logoff at the
hard stop → `TerminateProcess` only if policy explicitly allows and the event is audited.

## 7. Offline application, expiry, reboot

- AppLocker policy and HKLM policy values are stored on disk and re-applied at boot/logon by the
  AppID service, so a *block* survives reboot and offline operation (EVD-200/201 mechanism).
- *Expiry* is different: the policy does not carry a timer. Either (a) the SYSTEM service holds a
  signed lease with an absolute expiry and toggles policy on/off, or (b) a task re-evaluates at
  logon/unlock. Both are local, so expiry works offline if the last known lease had an end time.
- REQ-022/024 (bounded offline, clock tamper) are **not** solved by AppLocker; they need the
  lease/clock logic already modelled in TIME-POC-003 (LOGIC-ONLY), anchored to a monotonic or
  server-signed expiry rather than `GetSystemTime`.
- Toggling AppLocker on/off per session requires a policy refresh; the latency of that refresh is
  `UNKNOWN` and must be measured (WIN-POC-003).

## 8. Edition matrix

| Capability | Home | Pro | Enterprise/Education | Evidence |
|---|---|---|---|---|
| AppLocker enforcement | Claimed yes (Win10 2004+/Win11); disputed in practice | Claimed yes; GP-deployed rules historically Enterprise-only | Yes | EVD-200, EVD-205 |
| AppLocker PowerShell cmdlets | No | Yes | Yes | EVD-201 |
| AppLocker via MDM/CSP | Yes | Yes | Yes | EVD-203 |
| `gpedit.msc` / local security policy | No | Yes | Yes | (needs EVD; commonly documented) |
| App Control for Business (WDAC) | No | Yes | Yes | EVD-202 |
| Family Safety app limits | Yes (Microsoft account) | Yes | Yes | EVD-206 |
| BitLocker/TPM-backed secrets for agent keys | Limited (device encryption only) | Yes | Yes | UNKNOWN — not verified here |

**Decisive unknown:** if the target PC is Home, the only policy-provisioning paths are MDM/CSP
(needs an MDM enrolment we do not have) or undocumented registry writes; the GP path is closed.

## 9. PoC table (all BLOCKED)

| ID | Hypothesis | Precondition to unblock | Success criterion |
|---|---|---|---|
| WIN-POC-001 | HYP-008 / REQ-047 | Windows 10 22H2 **or** 11 23H2+ VM (VMware/Hyper-V), one admin + one standard child account, edition recorded (Home and Pro run separately) | Deny rule blocks the child's `.exe`; admin and unlisted apps unaffected |
| WIN-POC-002 | HYP-010 / REQ-018,029 | Same host + signed lease fixture | Bounded unlock applies, expires |
| WIN-POC-003 | HYP-010 / REQ-020 | Same host; measure policy refresh latency | Restriction returns ≤ stated bound |
| WIN-POC-004 | HYP-008 / REQ-065 | Host + router with API | Web limited, education allowed |
| WIN-POC-005 | HYP-008 / REQ-048 | Host + an offline-capable game (e.g. installed Steam title in offline mode) | Game blocked with NIC disabled |
| WIN-POC-006 | HYP-010 / REQ-022,023 | Host, server unreachable, clock changed forward | No indefinite unlock |
| WIN-POC-007 | HYP-022 / REQ-021 | Host, reboot cycles | Restriction restored after reboot |
| WIN-POC-008 | HYP-009 / REQ-053,054 | Host + a game with unsaved state | Active-use minutes match manual observation ±10%; `WM_CLOSE` path loses no progress, force-kill documented |
| WIN-POC-009 | HYP-008 / REQ-056 | Host, child standard user, product installed as MSI by admin | Child cannot stop service, delete task, or uninstall via normal UI |

Minimum viable unblock for 001/003/007/009: **one Windows 11 VM (both Home and Pro images) + two
local accounts**. No licences beyond the VM images.

## 10. Bypass and failure modes

1. **Copy the game out of a path-ruled folder** into `%USERPROFILE%` and run it — path rules fail.
2. **Rename the exe** — hash and publisher rules hold; path rules hold only if the directory is ruled.
3. **Game patch** changes the hash — hash rule silently stops blocking until policy refresh.
4. **Launcher vs game binary** — Steam/Epic start the real exe from another directory; block the
   launcher and the game may still be startable, block the game and the launcher still runs.
5. **Unsigned/indie titles** — no publisher rule possible; fall back to path/hash with the weaknesses above.
6. **AppID service disabled** — if the child (or a "PC optimizer") stops it, AppLocker stops enforcing. Needs a watchdog and detection (REQ-058).
7. **Second admin account / Safe Mode / USB boot** — defeats everything; document as accepted.
8. **Per-user agent killed** — enforcement must not depend on it; the SYSTEM service is the authority.
9. **UIPI** — an agent running as the child cannot post `WM_CLOSE` to an elevated game window (EVD-212).
10. **Fullscreen/D3D** — notifications suppressed; use `SHQueryUserNotificationState` before UI (EVD-210).

## 11. Evidence register

| ID | Source | Claim | Status |
|---|---|---|---|
| EVD-200 | learn.microsoft.com — *Requirements to use AppLocker* | All editions enforce from Win10 2004 (KB5024351) and all Win11; GP-deployed rules Enterprise/Server only before 2004; MDM on all editions | DOCUMENTED |
| EVD-201 | learn.microsoft.com — *App Control feature availability* | App Control PowerShell cmdlets unavailable on Home; policies effective on all editions | DOCUMENTED |
| EVD-202 | learn.microsoft.com — *Application Control for Windows* | App Control for Business editions: Pro, Enterprise, Pro Education/SE, Education (no Home) | DOCUMENTED |
| EVD-203 | learn.microsoft.com — *AppLocker CSP* | CSP applicability: Home/Pro/SE/Business/Enterprise/Education all Yes | DOCUMENTED |
| EVD-204 | learn.microsoft.com — *Understanding AppLocker rule condition types* | Publisher needs a signature and is version-sensitive; path rules cover subdirectories; hash is unique per file version | DOCUMENTED |
| EVD-205 | learn.microsoft.com Q&A — *Why is AppLocker not working on Home* | Community claim that Home/Pro silently do not enforce (AppID driver does not load enforcement) | UNOFFICIAL — conflicts with EVD-200; resolve by PoC |
| EVD-206 | support.microsoft.com — *Set app and game limits* | Family Safety sets per-app/game daily limits and schedules across Windows/Xbox/Android | DOCUMENTED |
| EVD-207 | support.microsoft.com — *Set screen time limits across devices* | Screen time is per-platform (Windows/Xbox/Android), set from the app/dashboard | DOCUMENTED |
| EVD-208 | learn.microsoft.com — `GetForegroundWindow` | Returns HWND of the window the user is working with; may be NULL transiently | DOCUMENTED |
| EVD-209 | learn.microsoft.com — `GetLastInputInfo` | Session-specific idle detection; tick value not guaranteed monotonic | DOCUMENTED |
| EVD-210 | learn.microsoft.com — `SHQueryUserNotificationState` | Reports `QUNS_RUNNING_D3D_FULL_SCREEN`/`QUNS_BUSY`/`QUNS_PRESENTATION_MODE`; no notification on fullscreen start/stop | DOCUMENTED |
| EVD-211 | learn.microsoft.com — `TerminateProcess` | Unconditional exit; needs `PROCESS_TERMINATE`; DLL global state may be compromised | DOCUMENTED |
| EVD-212 | learn.microsoft.com — `PostMessageW` | Posting subject to UIPI: only to equal/lower integrity queues | DOCUMENTED |

Limitation on capture: `learn.microsoft.com` security pages returned HTTP 403 to the extractor; bodies
for EVD-204 were read in a real browser, EVD-200/201/202/203 via the search index snippet of the same
pages. Re-verify quotes before publication.

## 12. UNKNOWNs

- Actual enforcement on Windows 11 **Home** 23H2/24H2 (EVD-200 vs EVD-205 conflict) — the single
  most decision-relevant gap.
- Whether a standard user can stop an admin-installed SYSTEM service on current builds (expected no;
  unverified).
- AppLocker policy refresh latency when toggling an allow/deny rule at runtime.
- Family Safety offline behaviour and whether its per-app limits cover non-Store desktop games
  (delegated to EVD-250+; do not assume).
- Whether Steam/Epic launcher chains can be covered by one rule set.
- WDAC signed-policy issuance cost for a hobby project (no source fetched).

## 13. Implications

- **Do not depend on AppLocker alone.** It is the cheapest correct primitive for "block this exe at
  launch", but it is edition-fragile, silently fails if AppID is stopped, and needs a signed,
  server-side rule generator per game patch if hash rules are used.
- A **thin SYSTEM service + per-user agent** is the only design that can satisfy REQ-021/022/024/056
  together: the service owns policy, lease and timer; the agent only measures and shows UI.
- Ship as an **admin-installed MSI** (per-machine), never a per-user install — that alone blocks the
  casual uninstall path.
- Treat Force-kill as a policy-audited last resort; default to **block-at-launch**.
- If the target is Home edition, the plan must pivot to MDM/CSP or accept a documented gap; this
  needs the edition confirmed before any architecture is locked.

## 14. What would change this verdict

A single Windows 11 Home VM run of WIN-POC-001 (deny rule + standard user) decides the edition
question outright: if blocking works, AppLocker is the primary mechanism on all editions; if it
silently no-ops, Home requires the service-only path and Pro/Enterprise becomes a stated
prerequisite. WIN-POC-009 then decides whether the service model is tamper-resistant enough for
REQ-056/057 or needs an additional watchdog.
