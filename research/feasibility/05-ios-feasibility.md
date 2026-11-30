# 05 — iOS Enforcement Mechanics Feasibility

**Workstream:** B (iOS) | **Status:** DESK RESEARCH — all PoCs BLOCKED
**Date:** 2026-11-30 | **Scope:** Screen Time API enforcement mechanics only (app/category/web shielding, policy delivery, usage data). Distribution/store review is out of scope for this file.
**Researcher role:** independent feasibility research, documentary evidence only. No device attached.

## 1. Executive verdict

| # | Question | Status | Conf. | Answer |
|---|---|---|---|---|
| 1 | Shield individually selected apps? | DOCUMENTED | High | Yes — `ShieldSettings.applications` (set of `ApplicationToken`) |
| 2 | Shield whole categories? | DOCUMENTED | High | Yes — `ShieldSettings.applicationCategories` (`ActivityCategoryPolicy`) |
| 3 | Shield selected web domains? | CONDITIONAL | High | Yes for Safari and browsers that report via `STWebpageController`; other browsers not covered |
| 4 | Does a shield block launch or just overlay? | DOCUMENTED | High | Overlay: icon dims + hourglass, system covers the app on launch; the app is not killed |
| 5 | Can the app clear its own shield programmatically? | DOCUMENTED | High | Yes — set the property to `nil` / `clearAllSettings()`, but the code must run **on the child device** |
| 6 | Can a server apply a policy with no child app launch? | UNSUPPORTED | Medium | No guaranteed path. Only system-scheduled extension callbacks run; silent push is unguaranteed |
| 7 | Do monitor events fire with the app terminated? | DOCUMENTED | High | Yes, they are extension callbacks — but "only when the device is in use" |
| 8 | Documented minimum interval granularity? | UNKNOWN | Low | `MonitoringError.intervalTooShort` exists; Apple publishes no numeric minimum |
| 9 | Export per-app usage to a server? | UNSUPPORTED | High | Report extension sandbox "prevents… making network requests or moving sensitive content outside" |
| 10 | Parent-device approve/deny of requests? | UNSUPPORTED | Medium | Only the one-off Family Controls authorization sheet; no request/approval API |
| 11 | Coexist with native Screen Time? | DOCUMENTED | Medium | Yes; system reconciles all settings — "doesn't guarantee" your values win |
| 12 | Shields persist across reboot? | CONDITIONAL | Medium | Persistence is the design of `ManagedSettingsStore`, but not stated in docs — needs PoC-001 |

## 2. Mechanism map

**Four frameworks, four jobs.** `FamilyControls` (identity/tokens + authorization), `ManagedSettings` (write enforcement state), `ManagedSettingsUI` (shield appearance/buttons), `DeviceActivity` (schedules, thresholds, reports).

**Tokens, not identifiers.** `FamilyActivitySelection` "holds opaque values that represent categories, applications, and web domains"; `Token<T>` is "a representation of an activity… that doesn't reveal its identity" (EVD-101, EVD-106). Selection comes from `FamilyActivityPicker`. Tokens are voided if authorization is revoked.

**What a shield does.** `ManagedSettingsStore.shield` → `ShieldSettings` with `applications`, `applicationCategories`, `webDomains`, plus category variants (`webDomainCategories`). A shield "dims the app's icon on the homescreen and applies an hourglass symbol. When the app launches, the system covers it with a view" (EVD-107). It is an overlay, not process termination — REQ-053's "graceful stop" is not achievable; the app is never killed. `ShieldActionDelegate` receives button taps and returns `.defer`/`.close`; `ShieldConfiguration` styles the sheet (EVD-115).

**Web filtering has two different levers.** `shield.webDomains` = arbitrary domain shielding. `WebContentSettings.blockedByFilter` = `FilterPolicy` (`.all(except:)`, `.auto(_:except:)`, `.none`, `.specific(_:)`), i.e. adult-content policy plus exceptions, not a general allowlist engine (EVD-105).

**Who applies settings.** `ManagedSettingsStore` "applies settings to the current user or device"; setting a value to `nil` "deletes your app's configuration for that setting from the device" (EVD-103). Settings are written by code executing **on that device** — there is no server-side write API. This is the central architectural constraint.

## 3. Requirement answers

- **REQ-045** (block apps): met at mechanism level. Selection is user-driven via the picker; parents select on the parent's own phone only if managing a Family Sharing child (authorization is per-device).
- **REQ-046** (web domains): partial. Safari + `STWebpageController` browsers only; Chrome/Firefox/DoH bypasses stand (EVD-109).
- **REQ-054** (measure usage): partial. Foreground time per app/category/domain is computed, but only inside the report extension and only rendered as a `DeviceActivityReport` SwiftUI view.
- **REQ-055** (policy latency): conditional and dependent on the child app being launched or the device waking into a scheduled interval.
- **REQ-057** (can't delete): documented — authorization means "the child user cannot delete the app that provides parental controls", and while ≥1 authorized app exists the child "can't sign out of iCloud" (EVD-100).
- **REQ-058** (revocation): detected via `AuthorizationCenter.authorizationStatus` (KVO), driven by "external events, such as a child graduating to an adult account, or a parent or guardian changing the status in Settings" (EVD-116).
- **REQ-019/020/021** (local expiry, reboot): a locally scheduled `DeviceActivitySchedule` + `intervalDidEnd` callback can re-apply a shield with no server contact; reboot behaviour unproven (PoC-001).

## 4. Requirement-relevant limits

1. **No remote write.** Any "server pushes policy" design degrades to "server stores intent; child device applies it when code runs".
2. **Monitor callbacks are device-use-gated.** "The system only invokes [intervalDidStart/End] when the device is in use" (EVD-112). A bedtime-lock schedule that starts while the phone is idle fires late.
3. **Extension sandbox is a one-way valve.** Usage numbers cannot leave the report extension; the host app can render them but the numbers must be re-derived or read visually — no API returns raw durations to the container app.
4. **Effective state is not yours alone.** "The system doesn't guarantee that the settings you specify govern the device's behavior… based on all the settings it receives" (EVD-103) — native Screen Time and your app both apply, highest restriction wins.
5. **Entitlement is a gate, not a formality.** `com.apple.developer.family-controls` must be requested by the Account Holder and approved by Apple; it covers development, Ad Hoc and App Store provisioning (EVD-114, EVD-117).

## 5. PoC specifications (all BLOCKED)

**Global blocker for IOS-POC-001…009:** no iPhone on the workstation, no simulator runtime, no signing identity, and no approved `com.apple.developer.family-controls` entitlement. Screen Time APIs do not function in the Simulator and require a real, signed device.

| ID | Hypothesis | Precondition that is missing | Success criterion |
|---|---|---|---|
| IOS-POC-001 | Shields survive reboot and re-assert without app launch | Signed build w/ entitlement on a device; supervised or Family-Sharing child Apple ID | After reboot, shielded app still shielded before app launch |
| IOS-POC-002 | Web-domain shield covers Safari and a third-party browser | Same + installed Chrome/Firefox | Domain shielded in Safari; result recorded per browser |
| IOS-POC-003 | Shield is an overlay; `ShieldActionDelegate` can defer/close | Same + Shield Action + Shield Configuration extensions | Tapping "Ask" defers and is observable; app not killed |
| IOS-POC-004 | App can clear its own shield from foreground and background | Same | `nil` write removes shield in both states; time-to-effect measured |
| IOS-POC-005 | Silent push applies a policy with app not running | Same + APNs + a week of delivery logging | Count of pushes that produced a state change vs. delivered |
| IOS-POC-006 | `intervalDidStart/End` accuracy for a 5-min and 60-min interval | Same; also needs `intervalTooShort` threshold probing | Δ between scheduled and observed callback times |
| IOS-POC-007 | Threshold event fires with app force-quit | Same | Event observed with app swiped away |
| IOS-POC-008 | Usage numbers can be exfiltrated off-device | Same | Any network egress from the report extension succeeds |
| IOS-POC-009 | Revoke authorization / delete app / enable native Screen Time | Same + a second parent device | Documented fail-safe state in each case |

## 6. Bypass and failure modes

- Child deletes the app → documented as prevented while authorized; unproven if authorization is revoked first.
- Child signs out of iCloud / changes Apple ID → documented blocked while an authorized app exists.
- Reinstall / restore from backup → entitlement and authorization state may reset; UNKNOWN.
- Third-party browser bypasses domain shields (REQ-062).
- Child toggles native Screen Time "Downtime" off — parent-controlled, but a second admin in Family Sharing can.
- Clock change: `DeviceActivitySchedule` uses calendar time; a device clock change can shift interval boundaries (REQ-024 unresolved).
- Server unreachable: no callback changes anything, so existing shield persists — safe-by-default, but earned-time activation cannot be delivered.

## 7. Evidence register (EVD-100…EVD-117)

All accessed 2026-11-30, Apple Developer Documentation, iOS 15.0+/16.0+ as noted.

| ID | Source | Claim |
|---|---|---|
| EVD-100 | FamilyControls framework overview | Child can't delete authorized app; can't sign out of iCloud |
| EVD-101 | `FamilyActivitySelection` | Opaque app/category/domain set; tokens voided on revoke |
| EVD-102 | ManagedSettings overview | Purpose of the framework and its relation to DeviceActivity |
| EVD-103 | `ManagedSettingsStore` | Per-device store; `nil` deletes config; system decides effective state |
| EVD-104 | `ShieldSettings` | `applications`, `applicationCategories`, `webDomains`, category variants |
| EVD-105 | `WebContentSettings.FilterPolicy` | `.all/.auto/.none/.specific` — content filters, not arbitrary allowlists |
| EVD-106 | `Token<T>` | Opaque activity representation |
| EVD-107 | `DeviceActivityMonitor` | Method set; shield = dimmed icon + hourglass + covering view |
| EVD-108 | `DeviceActivitySchedule` | Calendar-based monitoring window with warning callbacks |
| EVD-109 | `DeviceActivityEvent` | "frontmost on the screen"; web use only via `STWebpageController` |
| EVD-110 | `DeviceActivityReport` | Extension runs in sandbox, no network, no content egress |
| EVD-111 | `DeviceActivityFilter` | Filter by interval, user/device, app/category/domain subset |
| EVD-112 | `DeviceActivityCenter` | "system only invokes… when the device is in use" |
| EVD-113 | `DeviceActivityCenter.MonitoringError` | `intervalTooShort`, `intervalTooLong`, `excessiveActivities`, `unauthorized` |
| EVD-114 | "Requesting the Family Controls entitlement" | Account Holder request; Apple approval; extensions need same request |
| EVD-115 | `ShieldConfiguration` / ManagedSettingsUI overview | Shield appearance customisation; ManagedSettings does enforcement |
| EVD-116 | `AuthorizationCenter` | Status changes from external events; revoke API |
| EVD-117 | "Configuring Family Controls" (Xcode) | Entitlement provisioning for dev, Ad Hoc, App Store |

## 8. Limitations / UNKNOWNs

- Minimum `DeviceActivitySchedule` duration is **not** numerically documented — `intervalTooShort` only proves a lower bound exists.
- Reboot persistence, force-quit persistence, and reinstall behaviour are not documented statements; treated as CONDITIONAL.
- Silent-push delivery guarantees are outside the Screen Time docs entirely.
- No evidence found for a parent-device approval flow analogous to Ask to Buy for per-request time grants.
- tvOS 26.0 support for `ManagedSettingsStore` exists in metadata but is untested and out of scope here.

## 9. Implications for build

- Enforcement must be **device-authoritative**: the child device holds the truth and re-derives it locally; the server issues bounded leases, not instantaneous toggles.
- Design the wallet so an unreachable server means "existing shield persists" (REQ-023), which the API naturally does.
- Usage telemetry cannot be the control loop for REQ-012 — duration is visible only on-device. Local interval events plus a locally computed remaining-time budget are the only viable accounting path.
- Do not promise parent-initiated live lock from the parent's phone; the honest bound is "on next app launch or next scheduled device-use interval".

## 10. What would change this verdict

- An approved entitlement plus one device converts PoCs 001–009 from BLOCKED to runnable; results could raise #6, #8 and #12 from UNSUPPORTED/UNKNOWN to DOCUMENTED/VERIFIED.
- Any Apple documentation of a push-to-extension path would overturn #6.
- Any documented numeric minimum interval would resolve #8 without a device.
