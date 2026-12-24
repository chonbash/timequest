# 07 — macOS Feasibility

**Workstream:** D — macOS (MacBook, Ребёнок 1, 15)
**Status:** DESK RESEARCH COMPLETE / ALL DEVICE PoCs BLOCKED
**Date:** 2026-11-30
**Researcher role:** macOS Platform Researcher (independent of Workstream B — iOS conclusions are not reused)
**Evidence range:** EVD-300…EVD-349 (this report uses EVD-300…EVD-316)

**Context constraints.** One MacBook, model and macOS version UNKNOWN (`OQ-002`-adjacent, not yet asked
for macOS). No MDM enrolment today, no Apple Developer team, zero code-signing identities on the
research workstation, no secondary Mac available as a test device. The child is 15 and currently
UNKNOWN to be a standard (non-admin) user — `OQ-004`.

**Method note.** Apple's HTML pages are JS-rendered and `web_extract` returned 403; framework
availability was read from Apple's own DocC JSON endpoints (`/tutorials/data/documentation/<framework>.json`)
and support pages via search-indexed content. This is recorded because availability metadata is the
decisive evidence here.

---

## 1. Executive verdict

| # | Question | Status | Confidence | Answer |
|---|---|---|---|---|
| Q1 | Does macOS have Screen Time with app/website limits usable by a parent? | `DOCUMENTED` | High | Yes. Screen Time on Mac has Downtime, App Limits (apps, categories, websites), Communication Limits, Always Allowed and Content & Privacy, with a Screen Time passcode protecting changes. A parent in a Family Sharing group can manage a child's Mac remotely (EVD-300/301). |
| Q2 | Is the Screen Time API (`FamilyControls` / `ManagedSettings` / `DeviceActivity`) available natively on macOS? | `UNSUPPORTED` (native) / `UNKNOWN` (Catalyst behaviour) | High / Medium | All three are declared **iOS 15.0+, iPadOS 15.0+, Mac Catalyst 15.0+**. There is no native macOS availability. Apple's capability page states the capability "is available on iOS and visionOS" (EVD-302/303/304/307). Whether a Catalyst app's shields actually cover Mac apps is **not documented** — UNKNOWN, and it is the decisive experiment. |
| Q3 | Can a third party drive Screen Time (read usage, change limits) programmatically? | `UNSUPPORTED` | High | No public API for Screen Time settings or reports exists. The only framework family that can write shielding state is the one above, and on Mac it is Catalyst-only. |
| Q4 | Can a signed non-MDM app block another app for a standard user? | `UNKNOWN` (no supported mechanism found) | Medium | Nothing in Apple's public documentation gives a third-party app a supported way to prevent another Mac app from launching. Killing a user-owned process is possible but is not control and is trivially restarted. |
| Q5 | Is a kernel-level monitor (Endpoint Security) usable here? | `CONDITIONAL` (practically closed) | Medium | Endpoint Security exists on macOS 10.15+ (EVD-305) but requires an Apple-granted entitlement and a distribution story; it is designed for security products, not family time limits, and the approval outcome for a hobby project is UNKNOWN. |
| Q6 | Is MDM viable for a family Mac? | `UNSUPPORTED` for a household | Medium | Supervised/ADE Macs require Apple Business Manager or Apple School Manager, i.e. an organisation with a D-U-N-S number. A family cannot enrol. Configuration profiles installed manually are user-removable without supervision. |
| Q7 | Can usage be measured without covert surveillance? | `CONDITIONAL` | Medium | Screen Time's own per-app usage exists in the UI; no third-party read API. A custom agent would need Accessibility/AppleEvents or polling of the frontmost app — possible, but raises TCC prompts and privacy questions. |
| Q8 | Can the Mac consume a per-child time balance automatically? | `UNSUPPORTED` (today) / `UNKNOWN` (if Q2 Catalyst works) | Medium | Native Screen Time has no balance, no top-up and no API. The only plausible automated path is a Catalyst Screen Time app, which must first be proven to shield Mac apps. |
| Q9 | Is the Mac a P0 platform? | — | High | **No.** One device, owned by the 15-year-old, and the least automatable of the three general-purpose platforms. It is a P1 coverage item; failing it does not invalidate the product. |

**Overall verdict (D).** macOS is **partially controllable through Apple's own Screen Time, but not
programmatically**, exactly like iOS in spirit and worse in practice: the Screen Time API family is not
available natively on macOS, and no supported third-party mechanism to block Mac apps was found. The
honest options are (a) native Screen Time + parent manual action, (b) native Screen Time + a Catalyst
agent **if** MAC-POC-001 proves shields work on Mac, (c) a custom agent with Accessibility/TCC that
enforces visibility but is not tamper-proof, or (d) accept the Mac as a trust-based device.

`HYP-011` ("macOS can enforce app/web limits without MDM or unsupported mechanisms") is assessed as
**PARTIAL/CONDITIONAL**: Apple's own Screen Time can enforce, but only a human with the passcode can
change it, so the product's automatic top-up does not apply.

---

## 2. Mechanism map

### 2.1 Native Screen Time on macOS (the only supported enforcement)

| Mechanism | What it does | Limits that matter here |
|---|---|---|
| App Limits | Per-app, per-category and per-website daily limits | Set by a human in System Settings; applies to configured apps/categories; the "Ignore Limit / Ask For More Time" flow lets the child request more (EVD-301) |
| Downtime | Scheduled unusable window, with an allowlist | Schedule-based, not balance-based |
| Communication Limits + Always Allowed | Keeps chosen contacts/apps reachable | Useful for REQ-059 (communication must survive lockdown) |
| Content & Privacy | Ratings, web content filters | Not time-related |
| Screen Time passcode | Prevents the child changing settings; required to grant more time | This is the anti-tamper mechanism, and it is a 4-digit code held by the parent |
| Family Sharing | Parent manages the child's Mac from their own device | The parent-side action is manual, per request |

Two documented details are directly useful for the product design:

- A child can press "Ask For More Time", which sends the request to the parent for approval (EVD-301).
  This is a **native, supported, parent-approved unlock** — the closest Apple primitive to "grant extra
  time", but it is per-app-limit, not a wallet.
- "One More Minute" is allowed **once** per limit event for a child account (EVD-301). A design that
  assumes repeated self-service extensions is wrong.

### 2.2 Screen Time API (the thing that would make automation possible)

Availability read from Apple's DocC metadata (EVD-302/303/304):

| Framework | iOS | iPadOS | Mac Catalyst | macOS | tvOS |
|---|---|---|---|---|---|
| FamilyControls | 15.0 | 15.0 | 15.0 | — | — |
| ManagedSettings | 15.0 | 15.0 | 15.0 | — | — |
| ManagedSettingsUI | 15.0 | 15.0 | 15.0 | — | — |
| DeviceActivity | 15.0 | 15.0 | 15.0 | — | — |

Apple's Xcode capability page additionally states: "This capability is available on iOS and visionOS"
(EVD-307). **Interpretation (explicit, not a fact):** Mac Catalyst availability means an iPad app can
be built to run on Apple-silicon Macs; it does not establish that shields apply to native Mac apps,
and Apple's capability statement does not name Mac Catalyst. That gap is the experiment, not a
conclusion.

### 2.3 Endpoint Security / Network Extension

- Endpoint Security: `macOS 10.15+` (EVD-305) — a kernel-event client that can observe and, with
  entitlements, block process execution. Requires Apple approval for the entitlement and is aimed at
  security vendors; using it to time-limit a child's Mac is technically possible but is an
  enterprise-grade dependency with an opaque approval gate (`UNKNOWN`).
- Network Extension content filter: same entitlement-approval class; this is how commercial parental
  controls filter traffic on macOS. It gives web control, not app control, and not time accounting.

### 2.4 Non-MDM enforcement primitives (what a custom agent can and cannot do)

| Primitive | Reality |
|---|---|
| `NSWorkspace` / Accessibility to observe the frontmost app | Works with TCC consent (Accessibility); consent is per-app and revocable by the child in System Settings |
| AppleEvents / `NSRunningApplication.terminate()` | Can ask a user-owned app to quit; a standard user can relaunch it immediately |
| LaunchAgent/LaunchDaemon for persistence | A LaunchDaemon needs admin to install; a LaunchAgent in the child's session can be unloaded by the child |
| `kill -9` on the child's own process | Allowed (same UID), and pointless as control |
| Blocking launch | No supported API for a third-party app to prevent launch |
| Configuration profile without MDM | Installable, but removable by the user unless the device is supervised |

Consequence: a custom macOS agent can **observe, nag, and quit**, but cannot **prevent**. That is not
the same capability class as iOS shielding or Windows AppLocker, and must not be described as one.

### 2.5 MDM path

Supervision on macOS requires Automated Device Enrollment through Apple Business Manager / Apple
School Manager (organisation, D-U-N-S). A household has no lawful route to that enrolment. Manually
installed profiles are user-removable on an unsupervised Mac; therefore "MDM for the family" is
`UNSUPPORTED` (EVD-306, deployment guide class of evidence).

---

## 3. Requirement answers (macOS only)

| REQ | Requirement | Status | Note |
|---|---|---|---|
| REQ-049 | Block selected entertainment apps | `PARTIAL` | Native Screen Time App Limits do this (with passcode); a custom app cannot block. |
| REQ-050 | Block entertainment web domains | `PARTIAL` | Content & Privacy web filters + App Limits on Safari/websites; alternative browsers are not covered unless separately restricted. |
| REQ-018 | Child activates earned time on the device | `PARTIAL` | Only via the native "Ask For More Time" → parent approval, or parent changing the limit. No wallet. |
| REQ-019/020 | Automatic expiry / re-lock | `DOCUMENTED` | Native App Limits and Downtime expire automatically; the *native* mechanism is reliable. The custom mechanism is not. |
| REQ-021 | Survives reboot | `DOCUMENTED` | Screen Time limits are system settings, not app state. |
| REQ-022/023 | Offline / server-outage behaviour | `UNSUPPORTED` (no server involvement) | Native Screen Time is local; there is nothing to be stale. This is an argument *for* using it. |
| REQ-054 | Measure actual usage | `PARTIAL` | Native per-app usage exists; no third-party API to read it. |
| REQ-056/057/058 | Resist tampering / deletion / revocation | `PARTIAL` | Screen Time passcode protects settings; a custom app can be deleted or its TCC grant revoked. |
| REQ-090/091 | Lawful install and update | `CONDITIONAL` | Developer ID + notarization for a custom app; Screen Time itself needs no install. |
| REQ-059/060 | Communication and education stay available | `DOCUMENTED` | Always Allowed + Communication Limits are exactly this feature. |

---

## 4. PoC specifications — all BLOCKED

No Mac test device is enrolled, no signing identity exists, and no MDM is available. Each PoC states
the precise precondition; none has a result.

| ID | Hypothesis | What it must prove | Precondition to unblock | Status |
|---|---|---|---|---|
| MAC-POC-001 | HYP-011 | Build a minimal **Mac Catalyst** app using ManagedSettings that shields a chosen Mac app (e.g. a game) for a child account. Does the shield appear and block use on macOS? | Apple Developer team + Family Controls entitlement (development), a Mac running macOS ≥ 12 with a second standard-user account, child Apple Account | BLOCKED |
| MAC-POC-002 | HYP-011 | Web-domain shielding on macOS from the same Catalyst app; behaviour in Safari vs Chrome | As MAC-POC-001 + Chrome installed | BLOCKED |
| MAC-POC-003 | HYP-011 | Programmatic clear/re-apply of a shield from the Catalyst app without user interaction | As MAC-POC-001 | BLOCKED |
| MAC-POC-004 | HYP-011 | Scheduled expiry: shield returns via DeviceActivity interval end without the app being foregrounded | As MAC-POC-001 + a DeviceActivityMonitor extension | BLOCKED |
| MAC-POC-005 | HYP-011 | Offline behaviour: with networking disabled, does the shield persist and expire correctly? | As MAC-POC-001 | BLOCKED |
| MAC-POC-006 | HYP-022 | Reboot: does the shield survive, and does an expired lease stay expired? | As MAC-POC-001 | BLOCKED |
| MAC-POC-007 | HYP-023/024 | Usage measurement: can per-app active time be obtained lawfully (Screen Time UI only vs a Catalyst report extension vs an Accessibility poller)? | As MAC-POC-001 + a second agent build | BLOCKED |
| MAC-POC-008 | HYP-024 | Install/update path for a family Mac: Developer ID signing + notarization, Gatekeeper on first run, update mechanism, and what breaks on the next major macOS | Apple Developer Program membership ($99/yr), a Developer ID certificate, a test Mac | BLOCKED |

**Minimum experiment set if the owner wants one answer only:** MAC-POC-001. If Catalyst shields do not
cover Mac apps, macOS automation is closed and the Mac becomes a native-Screen-Time + manual device.
That single result changes the whole macOS verdict.

---

## 5. Bypass and failure modes (specific to macOS)

| Bypass | Works? | Why |
|---|---|---|
| Child holds the admin account | Yes | Can remove profiles, unload agents, change Screen Time passcode via account recovery |
| Child is standard user, knows the Screen Time passcode | Yes | Trivially changes limits |
| Delete the custom agent | Yes | Drag to Trash; no supervision = no protection |
| Revoke Accessibility/TCC grant | Yes | System Settings, per-app toggle |
| Use another browser | Yes for a custom web filter; partly mitigated by Content & Privacy | Native web filtering applies per browser; unmanaged browsers remain |
| Change system clock | Partly | Screen Time is schedule-based on local time; moving the clock shifts Downtime — documented behaviour risk, must be tested (MAC-POC-006 variant) |
| Boot into Recovery / another user | Yes | Out of scope for a family control system; would require firmware password |
| Use another device | Yes | Out of scope by definition; that is what the wallet is for |

Failure modes for a custom agent: TCC grant silently revoked after an OS update; app killed by the
system under memory pressure; accessibility permission reset on major upgrades; notarization ticket
invalid after certificate expiry. Each turns enforcement off silently, which is a
`fail-open` behaviour the product must detect and report.

---

## 6. Evidence register

| ID | Source | Section | Claim supported | Tier |
|---|---|---|---|---|
| EVD-300 | Apple Support — *Use Screen Time on your Mac* (HT210387) | "Downtime", "App Limits", passcode paragraph | Screen Time on Mac provides downtime, app limits, communication limits, always-allowed, content & privacy, passcode | 1 |
| EVD-301 | Apple Support — *Set time limits for apps and websites in Screen Time on Mac* | steps 3–6 + limit-reached flow | Parent manages a family member's Mac; child gets "Ask For More Time" and "One More Minute" once | 1 |
| EVD-302 | Apple Developer — *Family Controls* DocC metadata (`/tutorials/data/documentation/familycontrols.json`) | `metadata.platforms` | iOS 15.0, iPadOS 15.0, Mac Catalyst 15.0; no macOS, no tvOS | 1 |
| EVD-303 | Apple Developer — *Managed Settings* DocC metadata | `metadata.platforms` | Same availability list | 1 |
| EVD-304 | Apple Developer — *Device Activity* DocC metadata | `metadata.platforms` | Same availability list | 1 |
| EVD-305 | Apple Developer — *Endpoint Security* DocC metadata | `metadata.platforms` | macOS 10.15+ (and Mac Catalyst 13.0) | 1 |
| EVD-306 | Apple — *Apple Platform Deployment* (device management overview) | enrolment/supervision sections | Supervision and ADE are organisation features via ABM/ASM; manually installed profiles are removable | 2 |
| EVD-307 | Apple Developer — *Configuring Family Controls* (Xcode DocC JSON) | capability paragraph | "This capability is available on iOS and visionOS"; distribution entitlement supports development, Ad Hoc and App Store profiles | 1 |

**Unverified / gap:** whether Catalyst ManagedSettings shields Mac apps (EVD-302–304 show Catalyst
availability but not behaviour); Endpoint Security entitlement approval criteria for a non-security
product; Screen Time passcode recovery path for a child account; macOS 26-specific Screen Time
behaviour changes.

---

## 7. Implications for build / buy / integrate

1. **Do not build a macOS agent as the primary enforcement.** It cannot prevent launch without
   enterprise entitlements or MDM; it can only observe and nag.
2. **Integrate with native Screen Time** for the Mac: parent sets App Limits with a passcode; the
   product's role is to *tell the parent what to set* and to *record that the manual action happened*.
   That is Option C-lite for one device, not automation.
3. **MAC-POC-001 is cheap and decisive.** If a Catalyst Screen Time app shields Mac apps, macOS joins
   the automated set with the same architecture as iOS; if not, the Mac is a manual device and
   REQ-049/050 are `PARTIAL` permanently.
4. **Cost of ownership:** Developer ID + notarization + annual OS-update breakage, for one device, is
   poor value. Native Screen Time costs nothing and survives OS updates.

---

## 8. What would change this verdict

- MAC-POC-001 succeeding (Catalyst shields block a Mac app) → macOS moves to `CONDITIONAL`, automated,
  with the same iOS-style lease model.
- Documentation that a non-MDM app may use Endpoint Security for this purpose → revisit, but the
  approval gate remains.
- The owner confirming the Mac is admin-locked and the child uses a standard account → tamper
  resistance improves, enforcement option set does not.
- Any Apple announcement extending Family Controls to native macOS (watch each WWDC).
