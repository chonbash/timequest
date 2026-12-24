# 05b — iOS Distribution, Entitlement, Accounts and Data Export

**Workstream:** B (iOS) — distribution/account sub-study
**Status of all PoCs:** BLOCKED (no iOS hardware attached to research workstation)
**Date:** 2026-11-30
**Researcher role:** desk research only; no device runs. Desk ceiling is `DOCUMENTED`/`CONDITIONAL`.

Scope: can a custom iOS app for **one family** be installed, entitled, kept working and fed data
lawfully? Covers REQ-045, REQ-046, REQ-054, REQ-090.

---

## 1. Executive verdict

| Question | Status | Confidence | One-line answer | Evidence |
|---|---|---|---|---|
| Is Family Controls (Distribution) entitlement required? | DOCUMENTED | High | Yes — before distributing any app that uses Family Controls, the **Account Holder** must request it; Apple reviews and grants it as a *managed capability*. | EVD-150 |
| Are there published org-type restrictions (school/MDM/health)? | UNKNOWN | Low | The public docs describe only "Apple reviews your app"; the request form's criteria are behind Apple ID sign-in and were not readable here. No org-type list could be confirmed. | EVD-150, EVD-151 |
| Is approval distribution-method specific? | DOCUMENTED | High | The docs tell you to verify that "Provisioning Support lists all the distribution methods you need" — i.e. approval is scoped per distribution method, not blanket. | EVD-150 |
| Paid Apple Developer Program price | DOCUMENTED | High | "The Apple Developer Program is 99 USD per membership year." | EVD-152 |
| Organization enrollment needs a D-U-N-S number? | DOCUMENTED | High | Yes: legal entity, D-U-N-S Number (gov entities excluded), work email on org domain, public website. | EVD-152 |
| TestFlight as a lasting channel? | DOCUMENTED / UNSUPPORTED as permanent | High | 100 internal testers, 10,000 external; external group's **first build must pass App Review**; per-build expiry not confirmed here. Not a permanent install path. | EVD-153 |
| Unlisted App Store distribution? | CONDITIONAL | Medium | Requires App Review submission first; intended for "limited audiences" enumerated as employees/franchisees/partners/affiliates/students/attendees. A single family is not in that list. | EVD-154 |
| Ad Hoc 100 devices / 12-month profile | UNKNOWN | Low | Apple help pages are JS-rendered; not confirmed from an official page in this session. | — |
| What happens when a provisioning profile expires | UNKNOWN | Low | Not confirmed from an official page. Do not assume; PoC required. | — |
| Enterprise Program eligibility | UNKNOWN | Low | Only the program listing was seen; the 100-employee/internal-only criteria were not retrieved. | EVD-155 |
| Child Apple Account age rules, passcode ownership, leaving family group | UNKNOWN | Low | Apple Support pages not retrieved in budget; do not invent 13/17 rules. | — |
| Russia availability of Family Controls / Screen Time / child accounts | UNKNOWN | Low | No official statement found. | — |
| Can per-app usage be sent to a self-hosted server? | UNKNOWN | Low | Depends on App Review 5.1.x reading and on DeviceActivityReport's on-device rendering model; neither confirmed in writing here. | EVD-156 |

**Bottom line (interpretation, not fact):** the entitlement is the hard gate, and it is granted by
Apple review to a *distribution method*, not to a family. Any path that keeps the app running
without periodic renewal requires App Review — which means the product must be acceptable to App
Review as a parental-control app, not merely to the family.

---

## 2. Mechanism map

| Mechanism | What it gives | What it does not give |
|---|---|---|
| Family Controls entitlement (distribution) | API access to FamilyActivityPicker, shields, DeviceActivity | Not self-service; Account Holder request + Apple review; per-distribution-method provisioning support (EVD-150) |
| Development build (Xcode to device) | Fast iteration | Tied to a development profile; short validity (exact days UNKNOWN here) |
| Ad Hoc | Fixed device list, no review | Device cap and 12-month profile renewal (UNKNOWN, unconfirmed) |
| TestFlight | 10k external, review only on first external build (EVD-153) | Builds are betas, time-limited; not a shipping channel |
| Unlisted App Store | Direct-link install, all App Store regions (EVD-154) | Still full App Review; audience model is org/limited-audience oriented |
| Public App Store | Permanent, updatable | Full review, kids-data rules, public listing |
| Enterprise Program | Internal distribution (claimed) | Eligibility UNKNOWN; using it for a family is a licence question, not a technical one |

---

## 3. Requirement answers

- **REQ-045 (block selected apps, P0).** Technically the Family Controls + ManagedSettings shield path
  is the only documented iOS mechanism. It is gated by the entitlement in §1. Status:
  `CONDITIONAL` — conditional on entitlement approval and on an approved distribution method.
- **REQ-046 (block web domains, P1).** Depends on the same entitlement family; Safari-only shielding
  is the documented surface. Not evaluated further here; see main iOS report.
- **REQ-054 (measure actual usage, P0).** DeviceActivityReport is an app extension that renders
  activity data; whether raw per-app usage can leave the device for a self-hosted server is
  **UNKNOWN** (EVD-156). This is a data-export question with privacy-review consequences, not a
  pure API question.
- **REQ-090 (installed and kept working lawfully, P0).** `PARTIAL`. The only paths with no forced
  re-install are App Store (public or unlisted) and, transitionally, TestFlight. All require App
  Review. Ad Hoc/development builds sit on profiles whose expiry behaviour is **UNKNOWN** here and
  must be measured on a real device.

---

## 4. Platform / account branches

| Branch | Effect | Status |
|---|---|---|
| Individual Apple Developer account | No D-U-N-S; seller name is a person; entitlement request still required | DOCUMENTED for enrollment (EVD-152), UNKNOWN for entitlement outcome |
| Organization account | D-U-N-S + legal entity + domain email + website required | DOCUMENTED (EVD-152) |
| Child Apple Account in Family Sharing | Required for the child device to be managed by Screen Time APIs | UNKNOWN (age tiers not confirmed) |
| Supervised device (Apple Configurator/MDM) | Claimed to widen control surface | UNKNOWN — not verified from Apple Platform Deployment in budget |
| Region: Russia | App Store and payment availability questions unresolved | UNKNOWN |

---

## 5. PoC specifications (all BLOCKED)

| ID | Hypothesis | Status | Blocking precondition |
|---|---|---|---|
| IOS-POC-150 | A custom app with Family Controls can be installed on 2 family devices and shield an app for 30 days without re-install | BLOCKED | No iOS device; no paid developer account; no entitlement approval |
| IOS-POC-151 | Measure what a device does when its distribution profile expires (app launch behaviour, shield persistence) | BLOCKED | Requires an installed Ad Hoc/development build and 12 months, or a short-validity profile |
| IOS-POC-152 | DeviceActivityReport data can be exported off-device to a self-hosted endpoint | BLOCKED | Entitlement + a review-accepted justification |

Unblocking order: paid account → entitlement request outcome → device → distribution path.

---

## 6. Bypass and failure modes (specific)

- Child deletes the app or the profile: re-install requires the parent's device/account; enforcement
  stops the moment the app is gone.
- Child signs out of the managed Apple Account or leaves the family group: authorization is lost;
  Screen Time API control ends (exact mechanics **UNKNOWN**).
- Profile expiry silently disables an app that "worked yesterday" — an operational failure mode for
  a family that does not read Apple emails.
- TestFlight build expiry turns a working setup into a non-working one on a fixed date.
- App Review rejection of the entitlement or the app leaves an installed app unupdatable.

---

## 7. Evidence register

| ID | URL | Title / section | Claim | Limitations |
|---|---|---|---|---|
| EVD-150 | https://developer.apple.com/documentation/familycontrols/requesting-the-family-controls-entitlement | "Requesting the Family Controls entitlement" (Family Controls, accessed 2026-11-30) | Account Holder must request; Apple reviews; granted via managed capabilities; verify "Provisioning Support lists all the distribution methods you need"; extensions need the same request | No stated approval criteria or org-type restriction |
| EVD-151 | https://developer.apple.com/contact/request/family-controls-distribution | Family Controls distribution request form (linked from EVD-150) | This is the official request entry point | Form/criteria behind Apple ID sign-in; not readable anonymously → criteria UNKNOWN |
| EVD-152 | https://developer.apple.com/programs/enroll/ | Apple Developer Program enrollment | "The Apple Developer Program is 99 USD per membership year"; org needs legal entity, D-U-N-S, domain email, public website; fee waivers for nonprofit/education/government | Price varies by region; individual flow details not quoted |
| EVD-153 | https://developer.apple.com/testflight/ | TestFlight | 100 internal testers; up to 10,000 external; first build to an external group must be approved by App Review; up to 100 builds | 90-day build expiry not confirmed on this page |
| EVD-154 | https://developer.apple.com/support/unlisted-app-distribution/ | "Unlisted app distribution" | Must be on App Store or submitted to App Review; audiences enumerated (employees, franchisees, partners, affiliates, higher-ed students, conference attendees); link open to anyone with it; all App Store regions | No statement on family/personal use |
| EVD-155 | https://developer.apple.com/programs/ | Programs listing | Existence of Apple Developer Enterprise Program alongside the standard program | Eligibility criteria not retrieved |
| EVD-156 | https://developer.apple.com/documentation/familycontrols | Family Controls framework index | FamilyControlsMember "Account types", AuthorizationCenter, DeviceActivity reporting exist as documented surfaces | On-device vs exportable data not confirmed |

---

## 8. Limitations / UNKNOWNs

1. Entitlement approval criteria — no public text. Whether a single-family use case is approvable is
   **UNKNOWN** and is the single highest-risk item in this workstream.
2. Ad Hoc device cap, profile validity, and expiry behaviour — not confirmed from an official page.
3. TestFlight build expiry (commonly 90 days) — not confirmed in this session; treat as UNKNOWN.
4. Child account age tiers, Screen Time passcode ownership, leaving a family group — UNKNOWN.
5. Russia region behaviour for Family Controls / child accounts / App Store payments — UNKNOWN.
6. App Store Review Guidelines 5.1.4 (Kids) text — the guidelines page renders client-side; section
   text could not be extracted, so no wording is quoted. Status CONDITIONAL at best.
7. Supervised-device capabilities (Apple Platform Deployment) — not retrieved; no claim made.

---

## 9. Implications for build/buy/integrate

- Treat the **entitlement decision as a go/no-go gate**, ahead of any iOS engineering. It has a
  multi-week, opaque review with no published criteria.
- Plan for **App Review-grade** product quality and privacy posture, because every durable channel
  (public, unlisted, TestFlight external) passes through review.
- Do not plan a product that depends on Ad Hoc or development builds for long-term operation until
  profile expiry behaviour is measured.
- Assume per-app usage export may be restricted; design the parent-facing reporting so a
  device-local summary is sufficient if raw export is refused.

---

## 10. What would change this verdict

- Any published Apple statement of Family Controls approval criteria, or a documented rejection of a
  single-family/individual-developer request → would flip REQ-090 to UNSUPPORTED.
- A real-device run measuring app behaviour after profile expiry (IOS-POC-151) → would decide whether
  Ad Hoc is a usable fallback.
- A written App Review outcome for a self-hosted-usage parental app → would settle the data-export
  question.
