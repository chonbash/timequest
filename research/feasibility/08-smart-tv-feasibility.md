# 08 — Smart TV Feasibility (Tizen, webOS, Android TV, Google TV, tvOS)

**Workstream:** E — Smart TV
**Status:** DESK RESEARCH COMPLETE / ALL DEVICE PoCs BLOCKED
**Date:** 2026-11-30
**Researcher role:** Smart TV Researcher (independent, Workstream E)
**Evidence range:** EVD-400…EVD-499 (this report uses EVD-400…EVD-426)
**Scope:** whether a shared household Smart TV can (1) be restricted per child, (2) consume a per-child
time balance automatically, (3) report per-user viewing time, and (4) not be trivially bypassed by
input switching — on Tizen, webOS, Android TV, Google TV and tvOS.

**Hard context constraints (from `01-project-context.md`):** TV manufacturer, model, platform, firmware
and the existence of user profiles are **UNKNOWN** (`OQ-013`). Two children (15 and 12) share the
TV(s) with the parent. No TV hardware is attached to the research workstation, so no PoC can run and
none is marked `VERIFIED`.

---

## 1. Executive verdict

| # | Question | Status | Confidence | One-line answer |
|---|---|---|---|---|
| Q1 | Is there a documented **third-party API** to enumerate / launch / close apps on the TV? | `PARTIAL` | High | App *launch* is documented on Tizen (on-device app) and webOS (Luna, on-device); closing another app is **not** available to public third-party code on Tizen (partner privilege only) or webOS TV (deprecated / dev-mode only); no remote cloud API does any of this on any platform. |
| Q2 | Can a third party read the **foreground app** remotely? | `UNSUPPORTED` / `UNKNOWN` | Medium | No documented remote API on Tizen, webOS or tvOS. Android TV/Google TV allow it only from an app installed **on the TV** with a user-granted `PACKAGE_USAGE_STATS` permission. |
| Q3 | Can a third party read **per-user viewing time**? | `UNSUPPORTED` | High | No platform exposes per-person viewing time to third parties. Tizen's per-app duration API is explicitly mobile-only; webOS/tvOS expose nothing. |
| Q4 | Do native parental controls offer **per-app limits and PIN gating**? | `PARTIAL` | High | Samsung and LG offer PIN-gated **app locks** and rating locks, no time limits. Google TV offers a **per-profile daily time limit** (15-min steps, max 8 h). Apple TV Restrictions are rating/purchase based and Apple documents that they *may not apply* to App Store apps. |
| Q5 | Can native controls be changed **programmatically**? | `UNSUPPORTED` | High | No vendor documents any API for changing TV parental controls. Android TV exposes parental-control state **read-only** (`TvInputManager`). |
| Q6 | Does **Google Family Link** manage TV? | `PARTIAL` | High | Family Link can block/unblock apps and show app activity for a Google TV kids profile, but Google states time limits **can only be set on Google TV and cannot be set through Family Link**. No public Family Link API exists. |
| Q7 | Does **tvOS Screen Time** enforce anything on Apple TV? | `UNSUPPORTED` | High | Screen Time is documented for iPhone/iPad/Mac; `FamilyControls` is not available on tvOS. Apple TV has only device Restrictions + MDM payloads. |
| Q8 | Can the TV consume a **per-child balance automatically**? | `UNSUPPORTED` | High | No. The only native time budget (Google TV kids profile) is a fixed daily limit set on the TV, with no API, no top-up, no ledger. |
| Q9 | Is per-person identity on a **shared TV** resolvable? | `PARTIAL` | Medium | Only Google TV has a documented per-person container (kids profile + profile-lock PIN). Everywhere else identity is a manual session-owner choice. |
| Q10 | Can the TV be monitored (not enforced) from the network? | `DOCUMENTED` | Medium | Yes: official Home Assistant integrations expose on/off plus active app/source for webOS, Samsung and Apple TV — monitoring only. |
| Q11 | Does **input/source switching** bypass TV control? | `DOCUMENTED` | High | Yes: HDMI, antenna/DVB and external players are outside app-level control; only Google TV basic-TV device lock PIN-gates input switching. |

**Overall verdict (E):** the Smart TV is **manual-only** for per-child entertainment accounting. It can
be *natively* restricted in coarse, device-wide ways with a PIN, and on Google TV it can hold one fixed,
manually-set daily limit per child profile. It **cannot** be driven from the central wallet: no platform
provides a supported path for (a) per-child app blocking issued by a server, (b) reading who watched and
for how long, or (c) granting/expiring earned time. `HYP-012` is **REFUTED as stated** ("controlled
programmatically per user via official APIs"); it survives only as "partially controllable, per device,
manually".

---

## 2. Mechanism map — what actually exists

### 2.1 Tizen (Samsung Smart TV, 2015+; Tizen RT/legacy models excluded)

| Mechanism | What it is | Can / cannot |
|---|---|---|
| **Samsung Product API** (on-device web API, `$WEBAPIS/webapis/webapis.js`) | 20 documented APIs for apps running **on** the TV (EVD-400) | Includes `ProductInfo`, `TvInfo` ("manage the TV settings"), `SystemInfo`, `AppCommon`. The index contains **no** app-lifecycle, parental-control or usage-reporting API. `TvInfo` is documented as "manage the TV settings" with no enumerated parental or usage calls; its actual call surface is not published on that page. |
| **Tizen Web Device API — Application** (on-device) | `getAppsInfo()`, `getAppInfo()`, `getAppsContext()`, `launchAppControl()`, `kill(contextId)` (EVD-401) | Enumerate installed apps: public privilege `application.info`. **Kill: privilege level `partner`** (`appmanager.kill`) — unavailable to ordinary third-party apps. |
| **`getAppsUsageInfo()` / `ApplicationUsage.totalDuration`** | Per-app `totalCount`, `totalDuration` (seconds), `lastTime` (EVD-401) | Attractive but **unusable on TV**: "This method is available only on mobile devices. An attempt to call this method on other profile will result in throwing NotSupportedError." Device-wide anyway, never per person. |
| **SmartThings cloud API** | Capability/command model for device control (EVD-425) | Official device-control API. Whether it exposes TV app launch or per-app usage **could not be confirmed**: the production-capability reference page returned only its client-rendered navigation shell on 2026-11-30 (EVD-426). Community reports of `custom.launchapp` / `samsungvd.appControl` are **UNOFFICIAL** and are not treated as a capability here. |
| **Consumer parental controls** | Program Rating Lock, Channel Lock, **app lock by PIN** (EVD-402) | Device-wide, PIN-gated, **no time limits**, no per-user profiles documented, not API-addressable. |

### 2.2 webOS (LG)

| Mechanism | What it is | Can / cannot |
|---|---|---|
| **Luna `com.webos.applicationManager`** (on-device) | Documented methods: `launch`, `getAppLoadStatus` **only** (EVD-403) | Launch is documented. **No `close` method is documented for TV** in the TV reference. |
| **webOS OSE `applicationmanager`** | `close`, `closeByAppId`, `dev/closeByAppId` (EVD-404) | Marked "**Don't use this API in TV and signage. The API is deprecated in the platforms**"; `closeByAppId` is "Available only in developer mode (devmode)". |
| **SSAP over WebSocket** (`ws://<ip>:3000|3001`, "LG Connect Apps") | LAN control protocol used by the official Home Assistant integration (EVD-407, EVD-408) | Can switch source **and launch apps** (`select_source` with app names from `source_list`), send key presses, and read the current source. Protocol is not published by LG as a developer API → **UNOFFICIAL** surface, wrapped by an official HA integration. |
| **Parental controls** | TV rating lock, channel lock, **Application Locks**, **Input Locks**, all behind one password (EVD-405, EVD-406) | Device-wide PIN gating; LG states the lock "does not immediately apply to the app currently running". No time limits, no per-user profiles documented, no API. |

### 2.3 Android TV (generic) and Google TV

| Mechanism | What it is | Can / cannot |
|---|---|---|
| **TV app entry point** | `CATEGORY_LEANBACK_LAUNCHER` intent filter (EVD-418) | An app on the TV can be launched by intent; a third-party server cannot launch arbitrary apps remotely without a control app on the device. |
| **`UsageStatsManager`** | Foreground/usage events; `PACKAGE_USAGE_STATS` (EVD-415) | "declaring the permission implies intention… the user of the device still needs to grant permission through the Settings application". On-device only; per Android user, not per family member. |
| **`ActivityManager.killBackgroundProcesses`** | "immediately kill all **background** processes associated with the given package" (EVD-417) | Cannot close a foreground entertainment app. `force-stop` is ADB/system, i.e. not a supported third-party path. |
| **`TvInputManager` parental controls** | `isParentalControlsEnabled()`, `getBlockedRatings()`, `isRatingBlocked()` (EVD-416) | **Read-only** in the public API; no public setter. Applies to TV inputs/ratings, not to streaming apps. |
| **Google TV kids profile** | Per-profile app allowlist, **daily limit** ("intervals of 15 minutes, up to 8 hours"), downtime (EVD-412, EVD-413) | The only native per-child time budget on any TV platform. Set **on the TV**; Google: "You can only set these limits on Google TV and can't set them through Family Link." "may not be available in some regions or on some Google TV devices". |
| **Profile lock / device lock** | PIN to enter a profile; PIN when switching inputs in basic-TV mode (EVD-414) | The only documented identity barrier on a TV. |

### 2.4 tvOS (Apple TV)

| Mechanism | What it is | Can / cannot |
|---|---|---|
| **Restrictions** | 4-digit passcode; purchases/rentals, content by rating, app access by rating, Game Center, AirPlay (EVD-419) | Rating/purchase gating only. Apple's own note: "Restrictions may not apply to apps you download from the App Store" — per-app content must be restricted **inside each app**. No time budget. |
| **Screen Time** | Documented for iPhone/iPad/Mac (EVD-420) | Not a tvOS feature; no Screen Time schedule/limit section exists in the tvOS parental-controls guide. |
| **Family Controls framework** (the Screen-Time shielding entitlement) | Availability line: "iOS 15.0+, iPadOS 15.0+, Mac Catalyst 15.0+" (EVD-421). `DeviceActivity` availability could not be read (page returned navigation only) and is not relied on here. | **No tvOS availability** → an app cannot build a Screen-Time-style shield on Apple TV. |
| **MDM `Restrictions` payload** (`com.apple.applicationaccess`) | Supported on tvOS 9.0+; `allowAppInstallation` "introduced: n/a" for tvOS (EVD-423) | Can harden settings, cannot set a daily time budget. |
| **MDM `App Lock` payload** (`com.apple.app.lock`) | tvOS supported; "forces the selected app to open… prevents the use of other apps"; requires Automated Device Enrollment (EVD-422) | Kiosk mode: turns the Apple TV into a single-app device (defensible only for a dedicated educational/streaming appliance). |

---

## 3. Platform matrix

Legend: `DOCUMENTED` = official docs support it; `PARTIAL`; `UNOFFICIAL`; `UNSUPPORTED`; `UNKNOWN`.
All rows are desk-research only; nothing here is `VERIFIED`.

| Capability | Tizen (Samsung) | webOS (LG) | Android TV (generic) | Google TV | tvOS (Apple TV) |
|---|---|---|---|---|---|
| Enumerate installed apps | `DOCUMENTED` — `getAppsInfo`, public `application.info` (EVD-401) | `UNKNOWN` — TV Luna reference documents only `launch`/`getAppLoadStatus` (EVD-403) | `DOCUMENTED` — `getInstalledApplications` (on-device app) | same as Android TV | `UNSUPPORTED` — no cross-app enumeration for third parties |
| Launch an app | `DOCUMENTED` — `launchAppControl` (EVD-401); `UNOFFICIAL` via SmartThings | `DOCUMENTED` — Luna `launch` (EVD-403); `UNOFFICIAL` via SSAP/HA `select_source` (EVD-407) | `PARTIAL` — intent/`LEANBACK_LAUNCHER` from an on-device app (EVD-418) | same as Android TV | `UNOFFICIAL` — HA/pyatv `select_source` + deep links (EVD-411) |
| Close/stop the foreground app | `UNSUPPORTED` for third parties — `kill` needs **partner** privilege (EVD-401) | `UNSUPPORTED` — TV `close` deprecated; dev-mode only (EVD-403, EVD-404) | `UNSUPPORTED` — only background processes (EVD-417) | `UNSUPPORTED` | `UNSUPPORTED` |
| Read the foreground app remotely | `UNKNOWN` — `getAppsContext` lists running contexts, no documented foreground attribute (EVD-401) | `UNKNOWN` — not in the TV reference | `PARTIAL` — `UsageStatsManager`, on-device + user grant (EVD-415) | `PARTIAL` — same | `UNOFFICIAL` — HA shows "active app" via pyatv (EVD-411) |
| Read per-app usage duration | `UNSUPPORTED` — `getAppsUsageInfo` throws `NotSupportedError` off mobile (EVD-401) | `UNSUPPORTED` | `PARTIAL` — on-device only (EVD-415) | `PARTIAL` — on-device only | `UNSUPPORTED` |
| Read **per-user** viewing time | `UNSUPPORTED` | `UNSUPPORTED` | `UNSUPPORTED` | `PARTIAL` — natively per profile; not exposed to third parties | `UNSUPPORTED` |
| Native per-child **time budget** | `UNSUPPORTED` — no time limits (EVD-402) | `UNSUPPORTED` — no time limits (EVD-405) | `UNSUPPORTED` | `DOCUMENTED` — daily limit 15-min steps ≤ 8 h, set on TV only (EVD-412) | `UNSUPPORTED` |
| PIN-gated app blocking | `DOCUMENTED` — app lock by PIN (EVD-402) | `DOCUMENTED` — Application Locks (EVD-405) | via Google TV | `DOCUMENTED` — kids-profile app allowlist + profile lock (EVD-413, EVD-414) | `PARTIAL` — rating-based only; "may not apply" to App Store apps (EVD-419) |
| Change controls programmatically | `UNSUPPORTED` | `UNSUPPORTED` | `PARTIAL` read-only `TvInputManager` (EVD-416) | `UNSUPPORTED` | `UNSUPPORTED` |
| Per-person container on the TV | `UNSUPPORTED` (no profile system documented) | `UNKNOWN` (LG accounts exist; parental docs are device-wide) | profiles: `UNKNOWN` | `DOCUMENTED` — kids profile + profile lock PIN (EVD-413) | `PARTIAL` — Apple TV *app* profiles only, not OS-level |

**Reading of the matrix:** the two columns that matter for the product concept — *per-user time* and
*per-child automation* — are empty on four of five platforms, and on Google TV they exist only as a
manually configured native limit with no API.

---

## 4. Requirement answers

### 4.1 REQ-051 — "Smart TV: restrict entertainment per child/session" (P1)

**Status: `PARTIAL` (manual), split by platform.**

- *Per child:* only Google TV has a documented per-person container (kids profile). Samsung/LG/Apple TV
  controls are **device-wide**: once the PIN is entered, every person gets the same state. Therefore
  "per child" on Tizen/webOS/tvOS is **not enforceable** — the unit of control is the TV, not the child.
- *Per session:* no platform supports a session that starts on one child's balance and ends when it is
  spent. The closest native primitive is Google TV's daily limit, which is a *daily cap*, not a session
  lease: it cannot be topped up by earned time, cannot be split between siblings, and cannot be read or
  written by software.
- *Restriction mechanism available today:* PIN-gated app lock (Samsung, LG) or profile app allowlist
  (Google TV). Both are set by a human on the TV remote.

**Acceptance test in the catalogue** ("TV restriction is enforceable with a documented
manual/automated path") is met **only in the manual sense**.

### 4.2 REQ-006 / CAP-030 — "Shared devices support an explicit user-selection or session-owner mechanism" (P1)

See §5 (identity analysis). Verdict: `PARTIAL`, and the only defensible implementations are
**explicit child/parent selection** (Google TV profile switch, or a manual "who is watching?" step in
the parent app). Anything inferred (casting identity, app session, time of day) is `UNKNOWN` and must
not be used for accounting.

### 4.3 REQ-054 / CAP-005 — "Actual entertainment usage is measured" (P0, cross-platform)

**Status on TV: `UNSUPPORTED`.** No TV platform exposes per-person viewing duration to a third party.
Consequences:

- TV time cannot be debited from the central wallet by measurement; at best it can be **decremented by
  a declared session** ("child says: 30 minutes of Netflix") or by network-level presence (`10-network-*`).
- A device-local meter is impossible without a TV app, and a TV app is only installable on Tizen
  (developer mode / store) and Android TV (Play Store); LG and Apple TV have no supported third-party
  install path for a household.

### 4.4 REQ-053 — "Running entertainment can be stopped/paused without corrupting user data" (P1)

`UNSUPPORTED` on all five platforms for third-party code. No documented API closes another app:
Tizen requires partner privilege, webOS TV deprecated `close`, Android only kills background processes,
tvOS has none. The only supported "stop" is **power/screen off or input switch** by the user or via
HA — which the brief explicitly forbids counting as parental control.

### 4.5 REQ-018/019/020 — "child activates earned time on the device; expires locally; restriction restored" (P0)

`UNSUPPORTED` on TV. There is no local agent to receive a lease and no API to re-apply a restriction at
expiry. On Google TV the daily limit resets on Google's schedule, not on the family's ledger.

### 4.6 REQ-056/057 — "Control component resists casual tampering / cannot be trivially deleted" (P1)

Not applicable in the usual sense: there is no TV-side control component to delete. The residual
protection is the **TV's own PIN**. Its strength depends on the family changing the default PIN
(Samsung's default is `0000` per EVD-402) and on the child not observing it.

### 4.7 REQ-063 / REQ-064 — "Guest/adult account switching and input switching addressed" (P1/P2)

`DOCUMENTED` as an open bypass on Tizen, webOS and tvOS; `PARTIAL` mitigation on Google TV (profile
lock PIN; device lock PIN on input switching in basic-TV mode, EVD-414). HDMI-attached consoles/PCs and
antenna/DVB channels are outside every app-level control.

---

## 5. Per-user identity on a shared TV (hard point e)

The requirement is to attribute a viewing session to Ребёнок 1 (15) or Ребёнок 2 (12) — or to the parent —
on a device they share. The realistic options, and their reliability:

| Option | How it works | Documented? | Reliability | Failure modes |
|---|---|---|---|---|
| **1. Platform profile selection (Google TV kids profile)** | Child picks their profile; profile-lock PIN protects the adult profile (EVD-413, EVD-414) | Yes (Google TV only) | **Medium** — the only *structural* identity on any TV | PIN shoulder-surfed or shared between siblings; child watches from the adult profile if the PIN is known; not available on all devices/regions |
| **2. PIN-gated app lock (Samsung/LG)** | One PIN unlocks a locked app; no notion of *who* unlocked it | Yes (EVD-402, EVD-405) | **None for identity** — authenticates "a parent", not "which child" | Shared PIN; parent unlocks and walks away; the session is anonymous |
| **3. Per-profile app data (Netflix/YouTube profiles inside the app)** | Each child has a streaming profile | Vendor-side (not a TV API) | **Low** — content curation only, no time accounting, no API, easily switched | Child switches profile inside the app; nothing reaches the family ledger |
| **4. Casting identity (phone → TV)** | Infer the viewer from the casting device | **No** — no platform documents sender identity to a TV API | **Low / `UNKNOWN`** | Casting typically bypasses the TV profile entirely; two children share one phone is possible; cannot be relied on for money-like accounting |
| **5. Manual session selection ("who is watching?")** | Parent or child states the owner at session start; a timer or the parent app debits that child | Product-side only | **Medium-low** — honest, auditable, works on every TV | Child picks the sibling with more balance; requires a device to hand (phone) at session start; abandoned sessions must be closed by timeout |
| **6. Device-level identity (TV MAC/IP)** | Attribute the TV to one child | No | **None** — the TV is shared by definition | Both children use the same device |
| **7. Voice/face recognition on TV** | Not offered by any of the five platforms as a third-party API | No | **`UNSUPPORTED`** | Privacy: would conflict with `REQ-071` |

**Judgement.** Only option 1 gives a documented per-person container; only option 5 works on the
installed base. A defensible product design is: **Google TV kids profiles where available + explicit
manual session owner everywhere else, with a hard prompt (not inference)**. `HYP-025` ("shared TV user
identity can be established reliably enough for fair accounting") is **PARTIAL at best**: reliable only
as *declared* identity, never as *detected* identity. Sibling collusion (one child consuming the
other's balance) is not preventable at the TV layer and must be handled socially/parentally, which is a
product-honesty issue rather than an engineering one.

---

## 6. PoC specifications

All six are `BLOCKED`. The blocking precondition is the same class of fact in each case: **the actual
TV** — make, model, platform, firmware, region, and whether user profiles exist (`OQ-013`). No TV is
attached to the workstation, so no experiment may be claimed.

| ID | Hypothesis | REQ | Target | Status |
|---|---|---|---|---|
| TV-POC-001 | HYP-012 | REQ-051 | Actual TV (any platform) | BLOCKED |
| TV-POC-002 | HYP-012 | REQ-051 | Actual TV | BLOCKED |
| TV-POC-003 | HYP-012 | REQ-054 | Actual TV | BLOCKED |
| TV-POC-004 | HYP-012 | REQ-018/020 | Actual TV | BLOCKED |
| TV-POC-005 | HYP-025 | REQ-006 | Shared TV, both children | BLOCKED |
| TV-POC-006 | HYP-012 | REQ-064 | Actual TV + HDMI source | BLOCKED |

### TV-POC-001 — Native parental-control capability audit

- **Hypothesis:** the installed TV offers at least one PIN-gated per-app restriction and (on Google TV)
  a per-profile daily limit.
- **Linked requirements:** REQ-051, REQ-056.
- **Target device/OS:** the family's actual TV; platform and firmware **UNKNOWN**.
- **Preconditions/permissions:** physical access; the TV's current PIN; parental consent; a child
  present or informed (the brief requires informed consent for tests on a family member's device).
- **Hardware/accounts:** TV + remote; one streaming app installed (YouTube or Netflix); for Google TV, a
  Google Account able to create a kids profile in the family group.
- **APIs/mechanisms:** none — UI walk. Paths to try: Samsung `Settings > Broadcasting > Program Rating
  Lock`, `APPS > Settings > Lock/Unlock` (EVD-402); LG `All Settings > General > System > Safety >
  Application Lock / Input Lock` (EVD-405, EVD-406); Google TV `Settings > Accounts & Profiles > <kid> >
  Screen time > Daily limit`, `Settings > Privacy > Device lock` (EVD-412, EVD-414); Apple TV
  `Settings > General > Restrictions` (EVD-419).
- **Minimal implementation:** none (observation only).
- **Procedure:** (1) photograph the model/firmware screen; (2) record every parental item present;
  (3) lock one app, verify it requires the PIN after a power cycle; (4) on Google TV, set a 15-minute
  daily limit on a kids profile and verify enforcement and the profile-switch PIN.
- **Expected result:** Samsung/LG: app lock + rating locks, no time limits. Google TV: daily limit works.
  Apple TV: rating restrictions do not stop YouTube/Netflix content.
- **Success criteria:** documented inventory matches at least one of the three vendor patterns, and the
  PIN survives reboot.
- **Failure criteria:** no PIN lock available; lock is lost on power cycle; limit not enforced.
- **Negative/abuse scenarios:** child observes the PIN; default PIN `0000` never changed; lock applied to
  the wrong app; a limit set on the parent's profile by mistake.
- **Reproduction:** screenshots of each settings screen + a video of the lock prompt.
- **Actual result:** `BLOCKED` — need exact TV model, platform and firmware (OQ-013).
- **Evidence paths:** `research/poc/smart-tv/`, `research/feasibility/poc-results/` (empty).
- **Limitations:** one TV model proves one branch only; firmware updates change menu paths.
- **Impact:** decides whether the TV contributes *any* native per-child control or none.

### TV-POC-002 — Programmatic app launch / close / foreground read

- **Hypothesis:** the TV exposes a supported path to launch an app, close it, and report which app is in
  the foreground, usable from the family's own server.
- **Linked requirements:** REQ-051, REQ-053.
- **Target:** actual TV; branch-specific build.
- **Preconditions:** Tizen → Samsung seller certificate **or** developer mode on the TV; webOS → Developer
  Mode + `ares` CLI, or `LG Connect Apps` enabled; Android TV/Google TV → a debug build installed via
  Play internal testing (not ADB, per the brief); tvOS → none available.
- **Hardware/accounts:** TV, workstation, Samsung seller account (if Tizen), LG developer account (if
  webOS), Google Play Console (if Android TV).
- **APIs:** `tizen.application.launchAppControl` / `getAppsContext` / `kill` (EVD-401); Luna
  `com.webos.applicationManager/launch` (EVD-403); Android `LEANBACK_LAUNCHER` intent (EVD-418).
- **Minimal implementation:** a "controller" app installed **on the TV** that (1) lists installed apps,
  (2) launches YouTube by app id, (3) attempts to kill it, (4) reports the foreground app every 30 s.
- **Procedure:** install; launch; observe; attempt kill; power-cycle and repeat; verify what survives.
- **Expected result:** Tizen: launch works, kill fails with a privilege error, foreground unknown.
  webOS: launch works via SSAP; close unavailable on TV docs. Android TV: launch works; kill of a
  foreground app fails; usage requires the user to grant usage access in Settings.
- **Success criteria:** any platform where all three verbs work without ADB, dev-mode-only privileges or
  partner certificates.
- **Failure criteria:** kill requires partner/dev privilege (expected on Tizen/webOS); foreground
  unreadable; requires ADB (explicitly out of scope).
- **Negative/abuse scenarios:** child uninstalls the controller app; child disables developer mode;
  controller cannot see apps launched from the TV's own home screen.
- **Actual result:** `BLOCKED` — need exact TV model/platform; and a distribution path for the
  controller app on that platform.
- **Impact:** if all three verbs are unavailable, TV enforcement is manual by construction and no
  engineering effort should be spent on it.

### TV-POC-003 — Per-app usage measurement

- **Hypothesis:** per-app viewing duration can be read on the TV without an on-device app.
- **Linked requirements:** REQ-054, REQ-012.
- **Target:** actual TV; plus HA instance on the LAN.
- **Preconditions:** HA installed with the matching integration; TV on the same subnet (Samsung
  WebSocket connections do not cross subnets/VLANs, EVD-409).
- **APIs:** HA `media_player` attributes (`app_name`, `source`, `media_title`) for Apple TV/webOS/Samsung
  (EVD-407, EVD-409, EVD-411); Tizen `getAppsUsageInfo` (expected `NotSupportedError`, EVD-401); Android
  `UsageStatsManager` (EVD-415).
- **Procedure:** drive 30 minutes of YouTube; poll HA state every 10 s; compare wall-clock duration with
  what the platform reports; repeat with a paused video and with the TV on the home screen.
- **Expected result:** HA reports the *current* app, not a duration; sampling can approximate duration
  but cannot distinguish playback from a paused/idle app; no per-person attribution.
- **Success criteria:** measured duration within ±10 % of true playback for a single child on the TV.
- **Failure criteria:** state does not change on app switch; pauses counted as viewing; no app reported.
- **Negative scenarios:** child leaves YouTube paused to "burn" a sibling's balance; TV left on the home
  screen; app reports a generic name.
- **Actual result:** `BLOCKED` — need TV model + HA deployment (OQ-031).
- **Impact:** determines whether any TV time can be metered at all, or only declared by session.

### TV-POC-004 — Bounded unlock and automatic re-lock

- **Hypothesis:** a restriction applied by the family's system can expire on the TV without human action.
- **Linked requirements:** REQ-018, REQ-019, REQ-020.
- **Target:** actual TV.
- **Preconditions:** TV-POC-001 and TV-POC-002 must have produced at least one programmatic setter.
- **APIs:** none documented; this PoC is designed to *disprove* the existence of one.
- **Procedure:** attempt to (a) unlock a PIN-locked app from software, (b) re-lock it at a set time,
  (c) verify after a power cycle and after a network outage.
- **Expected result:** all attempts fail; the TV has no scheduler that a third party can write to.
- **Success criteria:** any documented, supported setter that persists across reboot.
- **Failure criteria:** only the remote's PIN entry changes state.
- **Negative scenarios:** parent unlocks "for five minutes" and forgets; child reboots the TV.
- **Actual result:** `BLOCKED` — precondition TV-POC-001/002 unmet (no TV).
- **Impact:** without this, earned time cannot be activated on the TV at all; the TV becomes a
  parent-operated device.

### TV-POC-005 — Shared-TV identity reliability

- **Hypothesis:** the system can know which child is consuming TV time, with acceptable fairness.
- **Linked requirements:** REQ-006, REQ-003.
- **Target:** actual TV with both children.
- **Preconditions:** informed consent of both children; a two-week observation window; Google TV kids
  profiles if available.
- **Procedure:** run the manual "who is watching?" flow for 14 days; log every mismatch the parent
  notices; separately test whether the Google TV profile switch is PIN-protected and whether the PIN is
  shared between siblings; test casting from each child's phone and record which profile the TV shows.
- **Expected result:** declared identity is usable but occasionally wrong; detected identity is not
  available; casting ignores the profile.
- **Success criteria:** ≤1 disputed session per week per child, and no case where the wrong child is
  charged without the parent noticing.
- **Failure criteria:** routine misattribution; sibling uses the other's balance; profile PIN known to
  both children.
- **Negative scenarios:** deliberate mis-selection; session left open; TV used by a guest.
- **Actual result:** `BLOCKED` — need TV model and family consent/observation window.
- **Impact:** sizes the "fairness debt" of a manual TV model and whether TV time should be a
  *family pool* rather than per-child (`OQ-025`, `OQ-033`).

### TV-POC-006 — Input / source / cast bypass

- **Hypothesis:** a child cannot trivially escape app-level TV control by changing input or casting.
- **Linked requirements:** REQ-064, REQ-061.
- **Target:** actual TV + one HDMI source + one phone.
- **Preconditions:** a console or PC attached by HDMI; a phone with YouTube/Netflix; the TV's input lock
  state recorded.
- **Procedure:** with YouTube locked, try (1) HDMI input, (2) antenna/DVB channel, (3) cast from a phone,
  (4) TV's own browser, (5) a second HDMI device. Record time-to-bypass for each.
- **Expected result:** 1, 2, 3, 5 succeed in seconds on Samsung/LG/Apple TV; on Google TV basic-TV mode
  the device lock requires the PIN for input switching (EVD-414) but casting behaviour is `UNKNOWN`.
- **Success criteria:** no path under 60 s for a motivated 15-year-old.
- **Failure criteria:** any path under 60 s (expected).
- **Negative scenarios:** the HDMI device is the console already covered by Workstream F; antenna is
  free-to-air and unmanaged.
- **Actual result:** `BLOCKED` — need TV model and attached sources.
- **Impact:** proves that app-level TV control is one of several doors; the TV cannot be the enforcement
  boundary.

---

## 7. Bypass and failure modes (concrete)

1. **Input switching.** HDMI console/PC, antenna/DVB, and a streaming stick plugged into HDMI all bypass
   app locks. Documented as available inputs on Samsung (key codes `KEY_HDMI`, `KEY_TV`, `KEY_SOURCE`,
   EVD-409) and LG (`source_list` contains HDMI entries, EVD-407).
2. **Casting.** A phone casting to the TV drives playback outside the TV's profile/app-lock context; no
   platform documents how casting interacts with a kids profile → `UNKNOWN`, treat as a bypass.
3. **PIN exposure.** Samsung ships default PIN `0000` (EVD-402); LG's default is "in the user manual"
   (EVD-406). A shared PIN between siblings collapses identity to "someone in the family".
4. **Lock does not bind the running app.** LG: "Lock does not immediately apply to the app currently
   running" (EVD-405). Same class of problem on Samsung (app lock is evaluated at launch).
5. **Apple TV Restrictions are porous.** Apple states restrictions "may not apply to apps you download
   from the App Store"; per-app content must be set inside each app (EVD-419). YouTube/Netflix content is
   not gated by the device passcode.
6. **TV app removal / developer mode.** Any TV-side helper requires developer mode (webOS) or a sideload
   (Tizen), both of which are visible, revocable and unsupported for household distribution.
7. **Network monitoring false positives.** HA reports the *app*, not the viewer, and keeps reporting the
   last app while the screen is idle — a paused video can look like viewing (TV-POC-003).
8. **Timezone/day boundary.** Native limits reset on the platform's clock/region; the family's day
   boundary will not match (relevant for the wallet, `REQ-010`).
9. **Firmware updates.** Menu paths and HA behaviour change between webOS/Tizen major versions
   (LG documents different paths for WebOS21/22/23 vs 4.5/5.0, EVD-406).

---

## 8. Evidence register

Access date for every row: **2026-11-30**. Tier per `00-research-plan.md` §4.

| ID | Source (title + URL) | Platform / version | Exact section or symbol | Claim supported | Tier | Limitations |
|---|---|---|---|---|---|---|
| EVD-400 | Samsung Developer — *Samsung Product API References for Smart TV*, https://developer.samsung.com/smarttv/develop/api-references/samsung-product-api-references.html | Tizen TV, API 2.3–10.0 | "Table 1. Samsung Product APIs for Smart TV" (20 APIs) | The on-TV API index contains no app-lifecycle, parental-control or usage API; `TvInfo` is described only as "manage the TV settings" | 1 | Index-level evidence; individual API pages not exhaustively read |
| EVD-401 | Samsung Developer — *Application API* (Tizen Web Device), https://developer.samsung.com/smarttv/develop/api-references/tizen-web-device-api-references/application-api.html | Tizen 1.0–4.0+ | `ApplicationManager.kill` — "Privilege level: partner, Privilege: http://tizen.org/privilege/appmanager.kill"; `getAppsUsageInfo` — "available only on mobile devices… NotSupportedError"; `ApplicationUsage.totalDuration`; `getAppsInfo` — `application.info` (public) | Enumerate = public; **kill = partner-only**; **usage stats unavailable on TV**; launch via `launchAppControl` documented | 1 | On-device app only; privilege approval not tested |
| EVD-402 | Samsung Support — *Make your Samsung TV, Smart Monitor, or projector kid friendly*, https://www.samsung.com/us/support/answer/ANS10005213 | Samsung TVs (US) | "Block programs by rating"; "Lock apps" (default PIN "0000") | Native controls = rating lock + per-app PIN lock; **no time limits**; device-wide | 1 | US region wording; menu names vary by year |
| EVD-403 | LG — *Application Manager* (webOS TV), https://webostv.developer.lge.com/develop/references/application-manager | webOS TV, Luna `com.webos.applicationManager` | "Methods" table: `launch`, `getAppLoadStatus` | Only launch/installed-check are documented for TV; **no `close`** | 1 | Page does not state remote-access permissions |
| EVD-404 | webOS Open Source Edition — *com.webos.service.applicationmanager*, https://webosose.org/docs/reference/ls2-api/com-webos-service-applicationmanager | webOS OSE (not TV) | `close` — "Don't use this API in TV and signage. The API is deprecated in the platforms"; `closeByAppId` — "Available only in developer mode (devmode)" | Closing apps is not a supported TV operation | 1 | OSE doc standing in for TV behaviour; TV doc omits the method entirely |
| EVD-405 | LG Support — *Parental Control - System Lock*, https://lg.com/ca_en/support/product-support/troubleshoot/help-library/cs-CT20098005-1399376138525 | webOS 5.0+ | "Application Locks" — "The lock function is not immediately available for the currently running application"; "Input Locks" | Device-wide PIN locks; running app not covered; **no time limits** | 1 | Regional (CA) page |
| EVD-406 | LG Support — *[LG webOS TV] – Parental Control*, https://lg.com/ca_en/support/product-support/troubleshoot/help-library/cs-CT52001643-1437129808411OLT | WebOS21/22/23, 4.5, 5.0 | "Lock Apps" — "Lock does not immediately apply to the app currently running"; "Safety → Enable" password | Same as EVD-405; confirms PIN default is model-manual dependent | 1 | — |
| EVD-407 | Home Assistant — *LG webOS TV*, https://www.home-assistant.io/integrations/webostv/ | HA 2026.11.3 | "Switching source with automation" (`source_list` incl. apps + HDMI); "enable LG Connect Apps"; ports 3000/3001 | LAN control can launch apps and read current source | 2 | SSAP protocol itself is not an LG-published API → UNOFFICIAL |
| EVD-408 | Home Assistant — *Command* (`webostv.command`), https://www.home-assistant.io/actions/webostv.command/ | HA 2026.11.3 | Opening paragraph; "full list of known endpoints is available in the aiowebostv endpoints reference" | Generic endpoints exist but are documented by a third-party library, not LG | 2 | Confirms unofficial status |
| EVD-409 | Home Assistant — *Samsung Smart TV*, https://www.home-assistant.io/integrations/samsungtv/ | HA 2026.11.3, Tizen 2016+ | "Supported functionality"; "Selecting a source"; "Known limitations — Subnet/VLAN restrictions"; key codes `KEY_HDMI`/`KEY_TV`/`KEY_SOURCE` | Source/app selection and key injection; apps exposed only on older models; no cross-subnet WebSocket | 2 | Underlying protocol (WebSocket/REST) is vendor-adjacent, not a documented public API |
| EVD-410 | Home Assistant — *Android Debug Bridge*, https://www.home-assistant.io/integrations/androidtv/ | HA 2026.11.3 | Title and "Device preparation" — ADB debugging must be enabled | HA's Android TV control is ADB-based, therefore not a supported product path | 2 | Confirms why ADB must not be counted |
| EVD-411 | Home Assistant — *Apple TV*, https://www.home-assistant.io/integrations/apple_tv/ | HA 2026.11.3 | "The Apple TV media player platform will create a Media Player entity… display the active app"; "LAUNCHING APPS" via `select_source`/deep links | Active app is observable and apps can be launched over the LAN | 2 | pyatv is a reverse-engineered protocol → UNOFFICIAL |
| EVD-412 | Google TV Help — *Use parental controls on Google TV*, https://support.google.com/googletv/answer/10070481?hl=en | Google TV | "Set a daily screen time limit" — "intervals of 15 minutes, up to 8 hours" | Native per-profile daily limit exists; **system-wide, not per app** | 1 | Region/device availability |
| EVD-413 | Google For Families Help — *Get started with a Google kids profile on Google TV*, https://support.google.com/families/answer/10491112?hl=en | Google TV kids profile | "Set a downtime and daily limits… **You can only set these limits on Google TV and can't set them through Family Link**"; "Monitor app activity… with Family Link"; "may not be available in some regions or on some Google TV devices" | Family Link ≠ TV time control; app block/monitor only; regional caveat | 1 | No API mentioned anywhere on the page |
| EVD-414 | Google TV Help — *Create a profile lock on Google TV*, https://support.google.com/googletv/answer/15330528?hl=en | Google TV | "you need a PIN to access your profile's content… and when switching profiles"; "device lock… PIN to access content on the TV and when switching inputs" (basic TV mode) | PIN identity gate; input-switch PIN only in basic-TV mode | 1 | Basic-TV mode requirement limits it |
| EVD-415 | Android Developers — *UsageStatsManager*, https://developer.android.com/reference/android/app/usage/UsageStatsManager | Android API (Ref 37.x) | Class description: "Most methods… require `android.permission.PACKAGE_USAGE_STATS`… the user… still needs to grant permission through the Settings application. See `Settings.ACTION_USAGE_ACCESS_SETTINGS`" | Foreground/usage data needs an on-device app + manual user grant | 1 | TV Settings may not expose the screen; not tested |
| EVD-416 | Android Developers — *TvInputManager*, https://developer.android.com/reference/android/media/tv/TvInputManager | Android API 21+ | "Public methods": `getBlockedRatings()`, `isParentalControlsEnabled()`, `isRatingBlocked()`; no setter listed | Parental-control **state is readable, not writable** by third parties | 1 | Applies to TV inputs/ratings, not apps |
| EVD-417 | Android Developers — *ActivityManager*, https://developer.android.com/reference/android/app/ActivityManager | Android API | `killBackgroundProcesses` — "kill all **background** processes associated with the given package" | No supported way to close a foreground app | 1 | Method body text is client-rendered; summary table used |
| EVD-418 | Android Developers — *Get started with TV apps*, https://developer.android.com/training/tv/start/start | Android TV | "App must declare… `CATEGORY_LEANBACK_LAUNCHER`" | TV apps are launched by intent from the device | 1 | Page served in Russian on 2026-11-30; wording translated in citation |
| EVD-419 | Apple Support — *Set up parental controls on Apple TV 4K*, https://support.apple.com/guide/tv/atvbbaf126df/tvos | tvOS 27 guide | "Включение ограничений" (4-digit passcode); "Примечание. Ограничения могут **не применяться** к приложениям, загруженным из App Store" | Restrictions = passcode + ratings/purchases; **not reliable for App Store apps**; no time budget | 1 | Page redirected to the ru-ru locale; translated |
| EVD-420 | Apple Support — *Use Screen Time to manage your child's iPhone or iPad*, https://support.apple.com/en-us/108806 | iOS/iPadOS/macOS/watchOS/visionOS 27 | Opening paragraph — devices named are iPhone, iPad, Mac (plus watchOS/visionOS) | Screen Time is not an Apple TV mechanism | 1 | Absence-based inference, corroborated by EVD-419 |
| EVD-421 | Apple Developer — *Family Controls*, https://developer.apple.com/documentation/familycontrols | Framework | Availability line: "iOS 15.0+, iPadOS 15.0+, Mac Catalyst 15.0+" | No tvOS availability → no Screen-Time-style shielding on Apple TV | 1 | Availability list is the authoritative signal |
| EVD-422 | Apple — *App Lock device management payload settings…*, https://support.apple.com/guide/deployment/dep80a981/web | tvOS 9+ | "forces the selected app to open on the device and prevents the use of other apps"; "Supported enrollment methods: Automated Device Enrollment" | Only supported way to pin an Apple TV to one app | 1 | Requires ADE → institution-grade enrolment |
| EVD-423 | Apple — *device-management: com.apple.applicationaccess.yaml*, https://github.com/apple/device-management/blob/release/mdm/profiles/com.apple.applicationaccess.yaml | tvOS 9.0+ | `tvOS: introduced: '9.0'`; `allowAppInstallation` → `tvOS: introduced: n/a` | Restrictions payload exists for tvOS but cannot block app installation | 1 | Apple's own machine-readable spec |
| EVD-424 | Apple Support — *Parental controls for Apple TV on the web*, https://support.apple.com/en-us/101657 | tv.apple.com | "Content restrictions set through parental controls on tv.apple.com only apply to Apple TV content on the web. You need to set up separate parental controls on your other devices." | Apple's controls are per-surface; no unified TV control | 1 | — |
| EVD-425 | SmartThings Developer — *Capabilities*, https://developer.smartthings.com/docs/devices/capabilities | SmartThings API | "Capabilities… Attributes… Commands"; link to "Production Capabilities" | Device control is capability-mediated; custom capabilities are out of the documented surface | 1 | — |
| EVD-426 | SmartThings Developer — *Production Capabilities*, https://developer.smartthings.com/docs/devices/capabilities/capabilities-reference | SmartThings API | Page body (navigation shell only on fetch) | Could **not** confirm which TV capabilities are production-grade | 1 | Client-rendered list unavailable → recorded as evidence **gap** |

---

## 9. Limitations and UNKNOWNs

| # | Unknown | Why it matters | How to close it |
|---|---|---|---|
| U1 | TV make/model/platform/firmware (`OQ-013`) | Selects one of five branches; every PoC is blocked on it | Owner answer |
| U2 | Whether the TV(s) support per-person profiles at all (Samsung/LG/Apple TV) | If not, per-child accounting on TV is impossible without a manual selector | TV-POC-001/005 |
| U3 | SmartThings production capability list for TV (EVD-426 gap) | Could contain a documented app-launch or usage capability | Fetch with a JS-capable client or the SmartThings CLI |
| U4 | Whether Google TV kids profiles are available in the family's region/device | Removes the only native per-person container | Owner answer + device check |
| U5 | Casting behaviour relative to kids profiles and app locks | A cast may defeat both | TV-POC-006 |
| U6 | Whether HA's `app_name`/`source` attributes are populated on the actual TV model | Determines whether any TV metering is possible | TV-POC-003 |
| U7 | LG account profiles vs. parental controls interaction | LG documents profiles on the consumer site but not in the parental-control articles | TV-POC-001 (LG branch) |
| U8 | Android TV Settings availability of the "Usage access" screen on TV builds | Without it, on-device metering is impossible | TV-POC-003 (Android TV branch) |
| U9 | Vendor terms for household sideloading (Tizen developer mode, webOS dev mode) | `REQ-089`, `HC-6` | Terms review (not performed here) |

No claim in this report is `VERIFIED`. The maximum status reached is `DOCUMENTED`.

---

## 10. Implications for build / buy / integrate

1. **Do not plan a TV agent.** There is nothing to install on LG or Apple TV, and on Samsung/Android TV
   any on-device app is blocked by certification, distribution or privilege — not by engineering effort.
2. **The TV cannot debit the wallet by measurement.** Any TV time must be a **declared session** with a
   timeout, or a **parent-initiated grant** (`REQ-029`), or it must be excluded from the ledger.
3. **Google TV is the only platform worth a conditional branch.** Kids profile + daily limit gives a
   real, native, per-child cap that the family can set once and rely on. It cannot be topped up by earned
   time, but it can act as a **hard ceiling** that the wallet never exceeds.
4. **Treat the TV as a shared family device, not as two devices.** Two viable product stances:
   - *TV = family pool*: one TV budget, not attributable; simplest and honest.
   - *TV = declared-owner session*: the child (or parent) states who is watching; the balance is debited
     on a timer with a hard stop enforced by **the family's own rule**, plus (Google TV) a native cap.
5. **Network monitoring is a real, cheap win.** HA already reports TV on/off and active app for webOS,
   Samsung and Apple TV. Use it to *notice* ("TV has been on Netflix for 90 minutes"), not to *enforce*.
6. **PIN hygiene is a product requirement**, not an implementation detail: change the default PIN, keep it
   from the children, and accept that a 15-year-old will eventually learn it.
7. **Do not invest in app-lock automation.** Every verb needed (set lock, close app, read foreground,
   read usage) is unsupported on at least three of the five platforms, and the only supported verbs are
   on-device and privilege-gated.
8. **`REQ-051` and `REQ-011` should be re-scoped** for TV: "TV restriction is enforceable with a
   documented **manual** path, plus a native daily cap on Google TV" — which the catalogue already
   anticipates in "Requirements likely to be re-scoped after evidence".

---

## 11. What would change this verdict

| Evidence | Effect |
|---|---|
| A documented SmartThings capability for TV app launch **and** per-app usage (closing U3) | Would upgrade Samsung from "manual" to "partially automatable" for launch/monitoring — still no per-user time or close |
| Owner reports a **Google TV / Chromecast with Google TV** device with kids profiles available in region | Makes the "native daily cap" branch real; TV becomes a hard ceiling rather than blind spot |
| TV-POC-003 shows HA `app_name` is reliable and switchable within seconds on the actual model | Enables coarse, session-level metering (with documented error modes) |
| A platform ships a documented parental-control API (e.g. Google TV limits or Family Link API) | Re-opens automated top-up; would need re-research, not assumption |
| Owner says both children always watch **together** | Collapses the identity problem; a family pool becomes fully adequate |
| Owner accepts a **single-app kiosk** Apple TV (MDM App Lock, EVD-422) or a dedicated streaming appliance | Converts tvOS from "uncontrollable" to "narrowly controllable", at the cost of the TV's other uses |

---

## 12. Handover notes

- `HYP-012` → recommend **REFUTED as stated** (`PARTIAL` at best) on the basis of EVD-400/401/403/404/416/419.
- `HYP-025` (shared-device identity) → **PARTIAL**: declared identity only; no detected identity on any platform.
- `HYP-026` (native controls + manual parent-approved session) → **SUPPORTED for manual**, `UNSUPPORTED`
  for automation.
- PoC register: `TV-POC-001…006` remain `BLOCKED`; blocker text in §6 is the precise precondition list to
  send to the owner alongside `OQ-013`.
- Cross-workstream dependency: TV bypass paths (HDMI, antenna, cast) overlap Workstream F (consoles) and
  Workstream G (network); this report only asserts what the TV APIs do, not how the console behaves.
