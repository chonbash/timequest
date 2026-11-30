# 20 — Evidence Register (index)

**Status:** DRAFT
**Date:** 2026-11-30
**Rule:** this file indexes evidence; the authoritative row (URL, section, claim, limitation, tier) lives
in the workstream report that owns the ID. It exists so a reviewer can trace any claim in one hop.

## 1. Allocation and counts

| Range | Workstream | Used | Authoritative table |
|---|---|---:|---|
| EVD-001…099 | A Market | 001–013 | 04-market-research.md §evidence |
| EVD-100…199 | B iOS | 100–117, 150–155 | 05-ios-feasibility.md, 05b-ios-distribution.md |
| EVD-200…299 | C Windows | 200–212, 250–264 | 06-windows-feasibility.md, 06b-windows-familysafety.md |
| EVD-300…399 | D macOS | 300–307 | 07-macos-feasibility.md §6 |
| EVD-400…499 | E Smart TV | 400–426 | 08-smart-tv-feasibility.md |
| EVD-500…599 | F Consoles | 500–522 | 09-console-feasibility.md |
| EVD-600…699 | G Network | 600–613 | 10-network-feasibility.md |
| EVD-700…799 | H Time | — (PoC artefacts instead) | 11-time-management, poc-results |
| EVD-800…899 | I Education | 800–806 + PoC artefacts | 12-ai-education-feasibility.md |
| EVD-900…999 | J Security | 900–906 | 13-security-feasibility.md |
| EVD-1000…1099 | K Deployment | 1000–1004 | 14-deployment-feasibility.md |
| **EVD-1100…1199** | **Lead verification** | **1101–1105** | this file §2 |

## 2. Lead-verified evidence (fetched by the research lead, not by a subagent)

These are the claims that would change the recommendation if they were wrong, so each was re-fetched
and read directly.

| ID | Source (URL) | Section / string | Claim supported | Tier | Limitation |
|---|---|---|---|---|---|
| EVD-1101 | `https://developer.apple.com/tutorials/data/documentation/familycontrols.json` | `metadata.platforms` | Family Controls is iOS 15.0, iPadOS 15.0, Mac Catalyst 15.0 — **no native macOS, no tvOS** | 1 | Availability metadata, not behaviour; Catalyst behaviour unproven |
| EVD-1102 | `.../documentation/xcode/configuring-family-controls.json` | capability paragraph | Capability "is available on iOS and visionOS"; the distribution entitlement "supports provisioning profiles for development, Ad Hoc, and App Store distribution" | 1 | Does not state approval criteria, which are behind Apple ID sign-in |
| EVD-1103 | `.../documentation/familycontrols.json` | framework description | "authorizing an app prevents the child user from deleting the app that provides parental controls"; while authorized, the child cannot sign out of iCloud | 1 | Applies to a **child** account authorized by a guardian; individual authorization is removable by design (see EVD-1106 note) |
| EVD-1104 | `https://support.microsoft.com/en-us/servicing/os/windows/docs/2026/11/microsoft-family-safety-app-for-windows-deprecation` | Summary + timeline | The Family Safety app for Windows is deprecated (Nov 2026), removed from Windows in a future version, Store acquisition stops; management moves to mobile app/web | 1 | Removal timing "late 2027" is a plan, not a guarantee |
| EVD-1105 | `https://support.google.com/families/answer/10491112?hl=en` | "With a kids profile, you can: …" | "You can only set these limits on Google TV and can't set them through Family Link" | 1 | Region/device availability caveat on the same page |

**Corollary evidence (same fetch, quoted for the design):** on `requestauthorization(for:)` Apple states
that for an individual, once approved, "the system removes any restrictions that prevent the user from
bypassing parental controls so the user can delete an authorized app or sign out of iCloud as needed."
This is why the child-account path is the only protected configuration, and it directly informs
RSK-003.

## 3. Evidence quality distribution

| Tier | Meaning | Where it dominates |
|---|---|---|
| 1 | Official vendor documentation / API reference | Apple, Microsoft, Google, Samsung, LG, Sony, Nintendo pages |
| 2 | Official samples, release notes, machine-readable specs (DocC JSON, device-management YAML) | Apple availability, MDM payloads |
| 5–6 | Third-party source, issue trackers | Unofficial API wrappers, HA integrations |
| 8 | Reproducible experiment | TIME-POC (18/18), EDU-POC (13/13), SEC-POC-002 |
| 9 | User reports | Only used to locate a behaviour, never as proof (e.g. Family Safety offline claims) |

## 4. Known weak evidence (flagged, not hidden)

| Claim | Why weak | Consequence |
|---|---|---|
| Microsoft Family Safety offline behaviour | No primary statement found; only Q&A/advisor answers (EVD-259 class) | Recorded UNKNOWN; WIN-POC-006 is P0 |
| AppLocker enforcement on Windows Home | Microsoft docs vs a Q&A thread conflict (EVD-200/205) | WIN-POC-001 on a Home VM settles it; matrix keeps `C` |
| iOS shield persistence across reboot | Store behaviour implies persistence; Apple does not state it | IOS-POC-006 |
| iOS minimum DeviceActivity interval | `intervalTooShort` proves a bound exists; no number published | UNKNOWN; PoC must measure |
| SmartThings production TV capabilities | Page returned a client-rendered shell | Recorded as gap U3 in 08 |
| Console offline enforcement | Vendor docs silent; field reports conflict | UNKNOWN; CON-POC-004 |
| Content licensing for item banks | No legal review possible in this study | UNKNOWN; OQ-021 + legal review |
| Prices of commercial products | Marketing pages change; RU storefront unverifiable | `~` ranges only in 04 |

## 5. What a reviewer should attack first

1. Any `D` that is really a UI feature (e.g. "the app has app limits" → is there an API?).
2. Any `C` whose condition is not stated in one sentence.
3. The leap from "shield exists" to "shield re-applies at expiry without the app running" (HYP-003).
4. The claim that a Windows standard user cannot stop the agent (WIN-POC-009 is unrun).
5. The 2.5/7 coverage score for Option A — it is a judgement, not a measurement.
6. Whether the lead's own EVD-1101…1105 reading is sufficient to carry the macOS and Windows verdicts.
