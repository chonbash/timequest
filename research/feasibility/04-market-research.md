# 04 — Market / Competitive Research (Workstream A)

**Status:** DRAFT — desk research, no product was purchased or trialled
**Date:** 2026-11-30
**Workstream:** A (Market) — evidence range `EVD-001…EVD-099`
**Scope:** ready-made parental-control and earn-screen-time products, plus network-level and home-automation enablers, assessed against the TimeQuest concept (one cross-device entertainment balance, topped up by verified educational work).
**Out of scope:** platform enforcement internals (Workstreams B–G), education verification quality (I), legal advice.

**Reading rule for this document.** Capability claims come from vendor *documentation* only. Vendor marketing pages are cited as **positioning evidence** and are never counted as capability proof. "No public API" is asserted only where (a) the vendor/its staff says so, or (b) a documented developer portal for that product does not exist after a defined search — both cases are labelled.

---

## 1. Executive verdict

| # | Key question | Verdict | Status | Confidence |
|---|---|---|---|---|
| Q1 | Is there a product with a central cross-device wallet + earned time + public API? | **No.** Earned-time products exist; cross-device single-wallet products exist; public APIs for consumer family products are essentially absent. The intersection is empty. | SUPPORTED (negative) | Medium-High |
| Q2 | Can a bought product serve as enforcement back-end behind a custom education layer? | **Only partly.** Apple Screen Time API (own app, iOS/macOS) and DNS-level APIs (NextDNS, AdGuard Home) are the only *documented programmable* layers. Microsoft Family Safety and Google Family Link have **no public API**; third-party wrappers are reverse-engineered and unsupported. | CONDITIONAL | High |
| Q3 | Is Buy-only sufficient for the core concept? | **No.** No purchasable product credits time from a verified educational result into one balance enforced on iOS + Windows + TV + console. Buy-only covers ≤ 2 of the 7 concept steps. | SUPPORTED (HYP-017) | High |
| Q4 | Is the "earn screen time" category commercially healthy? | **Mixed/consolidating.** The best-known earn-by-chore product (Screen Time Labs) has been absorbed into Qustodio and is being sunset (usable "through December 31, 2026"). | DOCUMENTED | High |
| Q5 | Does the family's likely jurisdiction (RU/unknown) constrain choice? | **Yes, materially.** Apple's built-in Screen Time is region-agnostic; several SaaS products are sold in restricted currencies/regions and store data abroad. | CONDITIONAL | Medium |
| Q6 | What is the realistic buy/integrate shape? | Build the wallet + education layer; use **Apple Screen Time API** on Apple devices, **own agent or MDM** on Windows, **DNS API** as a weak secondary layer, **manual native controls** for TV/console. | RECOMMENDATION (conditional) | Medium |

---

## 2. Mechanism map — what "market products" actually are

| Class | How enforcement works | What it can do | What it cannot do |
|---|---|---|---|
| OS-native family OS (Apple Screen Time, Google Family Link, Microsoft Family Safety) | Built-in OS service + family-account policy; child device enforces | per-child limits, app/web allow-lists, downtime, cross-device *limits* sync within one ecosystem | one balance across *different* OS ecosystems; earned time from external verification; API for external automation |
| Third-party agents (Qustodio, Mobicip, Kidslox, Bark, OurPact-legacy) | agent/app per device, sometimes MDM/profile on iOS; cloud dashboard | per-device limits, filters, location, reports | true cross-device wallet; offline-first enforcement; public policy API |
| Earn-time / chore-reward apps | reward engine + manual or OS-native limit change | "complete task → extra minutes" UX | enforcement it does not own; verification of learning; API |
| Network-level (NextDNS, AdGuard Home, Pi-hole) | DNS/DoH answer filtering per profile | whole-home coverage, category blocks, documented REST API, usage analytics | app-level control, offline game control, per-app time, child identity on shared devices |
| Home automation (Home Assistant) | integrations calling vendor clouds or LAN APIs | dashboards, notifications, household automation | any capability the underlying product lacks; unofficial integrations break |

---

## 3. Product comparison

Legend: `DOCUMENTED` = vendor docs describe it; `CONDITIONAL` = depends on plan/platform/region; `PARTIAL` = limited subset; `UNSUPPORTED` = vendor says no / mechanism absent; `UNKNOWN` = not established. Price column is **positioning only** (vendor pages were not all captured; figures marked `~` are unverified and must not be quoted as evidence).

| Product | OS / devices | Regional limits | App control | Web control | Offline game control | Single cross-device balance | Earned time | Educational mechanics | Public API | Programmatic policy change | Stats retrieval | Price | Cloud dependency | Children's data |
|---|---|---|---|---|---|---|---|---|---|---|---|---|---|---|
| **Apple Screen Time** (+ Family Controls / DeviceActivity / ManagedSettings) | iOS/iPadOS/macOS/watchOS/visionOS; no Windows/TV/console | Region-agnostic (built into OS); Family Sharing + Child Account required | DOCUMENTED (app limits, allow/block, shields) | DOCUMENTED (web content filters, domain allow-list) | PARTIAL — local enforcement continues offline; app-level, not "game session" | PARTIAL — settings sync across the child's Apple devices, but limits are per-device categories, not one consumable wallet | UNSUPPORTED (no earn model; parent grants "Ask to Buy"/extra time manually) | UNSUPPORTED | **DOCUMENTED** — on-device frameworks only; no server REST API; entitlement requires Apple approval | CONDITIONAL — only from an authorized app/extension on the device | PARTIAL — DeviceActivity reports/usage on device; no server export | Included with OS | Low for enforcement; Family Sharing/Apple Account needed | Apple's child-account privacy model; data stays in Apple ecosystem |
| **Google Family Link** | Android, ChromeOS; limited iOS (supervision of child's iPhone is NOT supported — child must be Android) | Requires supported country + child Google Account; RU availability UNKNOWN | DOCUMENTED (Android) | DOCUMENTED (Chrome filter) | PARTIAL — device lock/bedtime is local; per-app limits require connectivity to change | UNSUPPORTED (per-device daily limit) | PARTIAL — "bonus time" grant from parent app only | UNSUPPORTED | **UNSUPPORTED** — no official developer API; only unofficial clients exist (EVD-006/007) | UNOFFICIAL — reverse-engineered `kidsmanagement` endpoints, unversioned, breakable | UNOFFICIAL only | Free | High (Google account + cloud) | Google child-account regime (COPPA/GDPR-K style consent) |
| **Microsoft Family Safety** | Windows, Xbox, Android; iOS restricted (web filter via Edge only) | Account region; some features US-first | DOCUMENTED (Windows app/game limits, Xbox) | PARTIAL (Edge/Windows filter) | UNSUPPORTED — policy is server-evaluated; offline behaviour weak (see Workstream C) | UNSUPPORTED (per-device/per-platform limits) | PARTIAL — "add time"/request-extension, manual | UNSUPPORTED | **UNSUPPORTED** — Microsoft Family Safety engineer: "currently there is no public API" (EVD-004) | UNSUPPORTED; unofficial libraries hit `mobileaggregator.family.microsoft.com` (EVD-012) | UNOFFICIAL only | Free with MS account | High (server-side policy) | Microsoft family privacy terms |
| **Qustodio** | iOS, Android, Windows, macOS, Kindle; no TV/console | Sold in many countries; payment method/region restrictions UNKNOWN | DOCUMENTED | DOCUMENTED | PARTIAL — desktop/mobile agent enforces locally while running | UNSUPPORTED — limits per device/profile, no shared consumable balance | PARTIAL — "time requests"/manual grant | UNSUPPORTED | **UNSUPPORTED (no public developer API found)**; community Home Assistant integration exists, unofficial (EVD-009) | UNSUPPORTED | PARTIAL (dashboard/reports, paid tiers) | ~€50–100/yr family | High | GDPR-oriented DPA; child data processed in vendor cloud |
| **Bark** | iOS, Android, Windows, macOS, Chromebook | **US-centric**; non-US availability/payment CONDITIONAL | PARTIAL (app blocking is plan/platform dependent) | PARTIAL (monitoring-first, filtering secondary) | UNSUPPORTED | UNSUPPORTED | UNSUPPORTED | UNSUPPORTED | **UNSUPPORTED (no public API found)** | UNSUPPORTED | PARTIAL (alerts/reports) | ~$5–14/mo | High | Monitoring product — collects message/content signals; higher privacy exposure |
| **Mobicip** | iOS, Android, Windows, macOS, Chromebook, Kindle | Global sales, region restrictions UNKNOWN | DOCUMENTED | DOCUMENTED | PARTIAL | UNSUPPORTED | UNSUPPORTED | UNSUPPORTED | **UNSUPPORTED (no developer portal found)** (EVD-011) | UNSUPPORTED | PARTIAL | ~$50–100/yr | High | School-oriented DPA |
| **Kidslox** | iOS, Android, Windows, macOS, Amazon | Global; store availability varies | DOCUMENTED | DOCUMENTED | PARTIAL | UNSUPPORTED (modes per device) | UNSUPPORTED | UNSUPPORTED | **UNSUPPORTED (no public API found)** | UNSUPPORTED | PARTIAL | ~$60–100/yr | High | iOS enforcement uses MDM profile (EVD-010) — strong but coarse |
| **OurPact** | iOS/Android (legacy) | — | Historically strong (tamper alerts, app rules) | PARTIAL | UNSUPPORTED | UNSUPPORTED | PARTIAL (manual "allowance") | UNSUPPORTED | UNSUPPORTED | UNSUPPORTED | PARTIAL | — | High | **Product discontinued** per user reports; not a build-on candidate (EVD-013, low-grade source) |
| **Screen Time Labs** | iOS/Android/desktop | — | PARTIAL | PARTIAL | UNSUPPORTED | UNSUPPORTED | **Yes** — the canonical "earn minutes by completing tasks/chores" UX | Chores, not verified learning | UNSUPPORTED | UNSUPPORTED | PARTIAL | — | High | **Sunset**: "Screen Time is now Qustodio", usable "through December 31, 2026" (EVD-008) |
| **NextDNS** | Any device via DoH/DoT/app; per-profile | Global | UNSUPPORTED (DNS categories only) | DOCUMENTED (denylist/allowlist, categories, parental categories) | UNSUPPORTED (offline/console traffic invisible if bypassed) | UNSUPPORTED | UNSUPPORTED | UNSUPPORTED | **DOCUMENTED** — `https://api.nextdns.io`, `X-Api-Key`, profiles/analytics/logs endpoints; **API marked beta, may break** (EVD-005) | DOCUMENTED (profile CRUD, denylist) | DOCUMENTED (analytics/logs, query-level) | Free tier / ~$20/yr | Medium (needs DNS routing; offline = no control) | Logs contain domains; retention configurable |
| **AdGuard Home** (self-host) | Any device via DNS | Global, self-hosted | UNSUPPORTED | DOCUMENTED | UNSUPPORTED | UNSUPPORTED | UNSUPPORTED | UNSUPPORTED | **DOCUMENTED** — local REST API (`/control/…`) | DOCUMENTED | DOCUMENTED (query log/stats) | Free (self-host) | **Low** — runs on the family's Synology | Data stays local |
| **Home Assistant** (+ community integrations) | n/a — orchestration only | n/a | Inherits underlying product | Inherits | Inherits | n/a | n/a | n/a | Documented HA API, but integrations for family products are **UNOFFICIAL** (EVD-006/009/012) | CONDITIONAL (via unofficial wrappers) | CONDITIONAL | Free | Depends | Depends on wrappers |

---

## 4. Answers to the hard questions

### 4.1 Q1 — Is there a central cross-device wallet with earned time *and* a public API?

**No product in scope provides all three.** Decompose the claim:

| Sub-capability | Products that have it | Products that have it *with an API* |
|---|---|---|
| One time balance enforced on several devices | Apple Screen Time (within Apple only), Qustodio/Kidslox/Mobicip (per-profile dashboard, per-device enforcement) | Apple: on-device frameworks only, no REST |
| Earned time from tasks | Screen Time Labs (sunset), OurPact allowance (discontinued), Family Link bonus time (parent-granted) | none |
| Earned time from **verified educational work** | none found | none |
| Public policy API | NextDNS, AdGuard Home (network scope only) | NextDNS (beta), AdGuard Home (local) |

Interpretation: the market has solved **"parent grants minutes"** and **"parent sets limits per device"**, and has *not* solved **"machine-verified work credits a unit of time that is then spent anywhere"**. The wallet abstraction TimeQuest needs (REQ-011…REQ-027) is not a purchasable primitive. Evidence: EVD-001…EVD-013.

### 4.2 Q2 — Which products could be an enforcement back-end behind a custom education layer?

| Candidate | Realistic role | Blocking constraint | Verdict |
|---|---|---|---|
| **Apple Screen Time API (own app + DeviceActivity/ManagedSettings extensions)** | Primary iOS/macOS enforcer; app can shield categories/apps and read usage on device | Requires **Family Controls entitlement** (Apple approval) and a distribution path; no server API — the server can only send signed policy to the app | CONDITIONAL — best available, but this is "build", not "buy" |
| **Microsoft Family Safety** | Windows/Xbox enforcement as configured by a parent | **No public API** (EVD-004); only UI or reverse-engineered endpoints that require session/CSRF tokens and break silently | UNSUPPORTED as an integration; usable only as a manual fallback |
| **Google Family Link** | Android enforcement | No official API; unofficial `kidsmanagement` clients (EVD-006/007) are unversioned and documented as "not public, may change without notice" | UNOFFICIAL — acceptable only as an experiment, never as a product dependency |
| **Qustodio / Mobicip / Kidslox** | Whole-device filtering and reports; could be *configured* by a parent | No public API; cloud-only dashboards; per-device limits; no wallet semantics; per-seat cost for 5+ devices | UNSUPPORTED for automation; PARTIAL as manual companion |
| **NextDNS** | Household-wide filter; can hard-block entertainment domains outside an "allowed window" | DNS ≠ app control; bypassed by mobile data/VPN; cannot meter minutes or distinguish game from school portal on the same domain | PARTIAL — secondary layer only (aligns with HYP-015 being non-P0) |
| **AdGuard Home on the Synology** | Same as NextDNS, self-hosted, local API, no vendor cloud | Same DNS limitations; no per-child identity on shared devices | PARTIAL — cheapest secondary layer, no third-party data exposure |
| **Home Assistant + unofficial wrappers** | Parent-facing dashboard/notifications, automation glue | Every useful wrapper (Qustodio, Family Link, Family Safety) is community-reverse-engineered | UNOFFICIAL — prototype only |

Conclusion: the only *documented, intended* programmable enforcement surface in this market is **Apple's on-device Screen Time frameworks** and **DNS-provider APIs**. Everything else that automates Microsoft/Google family controls is reverse-engineered. This is the single most decision-relevant market finding.

### 4.3 Q3 — Is Buy-only sufficient?

Map the seven concept steps (01-project-context §1) against the best purchasable bundle:

| Concept step | Best bought coverage | Gap |
|---|---|---|
| 1. Base daily allowance | Yes (every product) | — |
| 2. Extra time earned by educational work | No product verifies learning | **core gap** |
| 3. Single child-owned balance across devices | No (per-device limits everywhere) | **core gap** |
| 4. Restriction when exhausted | Yes, per device | partial (no shared depletion) |
| 5. Credit after successful block | No | **core gap** |
| 6. Child activates extra time on chosen device | Manual parent action only | partial |
| 7. Auto re-restriction at end | Yes (native limits), weak offline in MS/Google | partial |

Buy-only therefore delivers ~2.5/7 steps. It **cannot** deliver steps 2, 3, 5 without a custom wallet + education layer, which is exactly HYP-017/HYP-019. Recommendation framing (not architecture): the purchase decision is "which enforcement substrate", not "which product replaces the product".

---

## 5. Platform / edition / region branches

| Branch | Effect on market choice | Status |
|---|---|---|
| Child devices are iPhones with unknown iOS version | Family Controls needs iOS 15+; Screen Time feature set differs sharply by iOS version (support doc references iOS 27 additions) | CONDITIONAL — device audit required |
| Children's iPhones are managed by the *parent's* Apple Account vs their own Child Accounts | Family Sharing + Child Account is a precondition for Screen Time management and for Family Controls authorization | CONDITIONAL |
| Windows edition (Home vs Pro/Education) | Family Safety works on Home; local policy/MDM options differ (Workstream C) | UNKNOWN |
| Region = Russia | Payment for US-centric SaaS (Bark) unreliable; Google/Microsoft family account availability and data-localisation posture unclear; Apple Screen Time is region-neutral | CONDITIONAL |
| Consoles/TV platform unknown | No product in scope covers console/TV with an API; native vendor controls + manual parent session only | UNKNOWN |
| Household already pays for a suite | Sunk-cost changes marginal cost of "buy" but not capability gaps | — |

---

## 6. Competitive positioning notes (marketing-grade only)

- **Qustodio** now markets itself as the consolidation point for the category (absorbed Screen Time Labs; "trusted by 9 million families"). Positioning evidence only (EVD-008).
- **Bark** sells monitoring/alerts, not time accounting — different job, and its data-collection posture conflicts with the brief's "no covert monitoring" constraint (`ASM-07`).
- **OurPact's** exit and **Screen Time Labs'** sunset both removed "earn minutes" UX from the market; the surviving suites are limit-setters, not reward engines.
- **Apple/Google/Microsoft** are converging on "one dashboard per ecosystem" — this *helps* per-device enforcement and *hurts* the cross-ecosystem wallet idea, because each vendor's limits are explicitly ecosystem-scoped.

---

## 7. Bypass and failure modes specific to bought/third-party products

| Failure mode | Products affected | Consequence for TimeQuest |
|---|---|---|
| Child uses mobile data or a VPN → DNS layer silent | NextDNS, AdGuard, all "web filter" claims | Network layer can't be primary; matches HYP-015 |
| Policy change requires cloud round-trip | MS Family Safety, Family Link, Qustodio | Earned time cannot be credited offline; conflicts with REQ-019/022 |
| Agent/app can be removed or its profile deleted | Third-party iOS agents (non-MDM), Android | Tamper resistance is MDM- or entitlement-grade only |
| Wrapper API drifts (session tokens, protobuf positions) | unofficial Family Link / Family Safety / Qustodio clients | Automation built on them is a maintenance liability, not a product |
| Per-seat pricing across 5–7 devices | Qustodio/Mobicip/Kidslox tiers | Cost scales with the family's device count, unlike a self-hosted control plane |
| Vendor sunset / acquisition | Screen Time Labs, OurPact | Any bought dependency must have an exit path; the education layer must survive it |

---

## 8. Evidence register

| ID | Source | Type | Claim supported | Status |
|---|---|---|---|---|
| EVD-001 | Apple, *Family Controls* framework reference, developer.apple.com/documentation/familycontrols (acc. 2026-11-30) | Primary docs | Authorization model; child authorization needs guardian approval; authorized app cannot be deleted by child; iCloud sign-out blocked while authorized; iOS/iPadOS 15+; visionOS authorization always fails | DOCUMENTED |
| EVD-002 | Apple Support, *Use Screen Time to manage your child's iPhone or iPad* (HT/108806, acc. 2026-11-30) | Primary docs | Family Sharing + Child Account required; settings sync across the family's devices when all on latest OS; iOS 27 adds controls | DOCUMENTED |
| EVD-003 | Apple, *DeviceActivity* framework index, developer.apple.com/documentation/deviceactivity (acc. 2026-11-30) | Primary docs (index page fetched; symbol pages not captured) | A usage-monitoring framework exists alongside Family Controls | PARTIAL |
| EVD-004 | Microsoft Learn Q&A #2647528, *Is there a Family Safety API?* — answer by Family Safety team developer (acc. 2026-11-30) | Vendor statement | "Currently there is no public API for Family Safety" | DOCUMENTED |
| EVD-005 | NextDNS, *API Documentation*, nextdns.github.io/api (acc. 2026-11-30) | Primary docs | `api.nextdns.io`, `X-Api-Key`; profiles, analytics, logs, denylist; API explicitly **beta**, may break | DOCUMENTED |
| EVD-006 | noiwid/HAFamilyLink, *Google Family Link – API Analysis* (GitHub, acc. 2026-11-30) | Reverse-engineering notes | Family Link API "is **not public** and may change without notice"; `kidsmanagement/v1` endpoints, positional payloads | UNOFFICIAL |
| EVD-007 | `tducret/familylink`, `ludufre/g-family-link`, `jantoebes/familylink-mcp` (GitHub, acc. 2026-11-30) | Community clients | Multiple unofficial clients exist; none reference an official API or ToS-permitted access | UNOFFICIAL |
| EVD-008 | Screen Time Labs homepage, screentimelabs.com (acc. 2026-11-30) | Positioning | "Screen Time is now Qustodio"; existing app usable "through December 31, 2026"; features listed as time limits/routines | DOCUMENTED (positioning) |
| EVD-009 | `matt-richardson/home-assistant-qustodio` (GitHub, acc. 2026-11-30) | Community integration | Qustodio has no official integration; HA integration is a fork, monitoring-oriented | UNOFFICIAL |
| EVD-010 | Kidslox support / third-party write-up on Kidslox iOS MDM profile (acc. 2026-11-30) | Secondary | Kidslox enforces on iOS via an MDM profile — coarse device-level control | PARTIAL (secondary) |
| EVD-011 | Searches for "Mobicip API developer documentation" returned no developer portal (acc. 2026-11-30) | Negative search | No public Mobicip API identified in search scope | UNKNOWN (absence) |
| EVD-012 | `pyfamilysafety` endpoint map, pantherale0.github.io/pyfamilysafety (acc. 2026-11-30) | Reverse-engineering docs | Microsoft family control surface is `mobileaggregator.family.microsoft.com` with refresh-token OAuth; unofficial | UNOFFICIAL |
| EVD-013 | Support-forum/user reports that OurPact is discontinued (acc. 2026-11-30) | Low-grade secondary | OurPact not a viable build-on candidate | UNKNOWN/Low |

---

## 9. Limitations / UNKNOWNs

- **No product was installed or trialled.** Every row is desk evidence; behaviour under real enforcement, especially offline, is unverified here and belongs to Workstreams B–G.
- **Prices are not evidenced.** Vendor pricing pages were not all captured; figures marked `~` are indicative only and must be re-verified before any cost comparison.
- **"No API" claims are scope-limited.** For Mobicip, Kidslox, Bark and Qustodio the finding is "no developer documentation found in this search", not "the vendor will never provide one". Qustodio has enterprise/school channels that may expose integrations not documented publicly — UNKNOWN.
- **Region = Russia was not tested.** Store availability, payment rails, and data-localisation posture for each vendor are UNKNOWN; Apple's built-in Screen Time is the only region-neutral option established here.
- **Apple entitlement economics** (Family Controls approval, distribution for family-only use) are Workstream B's subject and are not resolved by this report.
- **Console/TV coverage** in this market is dominated by native vendor controls; no third-party product with an API was found — UNKNOWN whether any exists.

---

## 10. Implications for build / buy / integrate

1. **There is no "buy" answer to the core value.** The market sells limit-setting; TimeQuest sells a wallet fed by verified work. Treat bought products as *enforcement substrate* or *manual fallback*, never as the product.
2. **The programmable surfaces are narrow and mostly first-party**: Apple's on-device Screen Time frameworks (entitlement-gated) and DNS REST APIs. Everything automating Microsoft/Google controls is reverse-engineered and unsuitable as a dependency.
3. **Network layer is worth having, not worth leading with.** NextDNS/AdGuard Home give household coverage and a real API, but DNS cannot meter minutes, cannot separate school portal from game on one domain, and dies to mobile data. It is defence-in-depth, consistent with HYP-015 being demoted.
4. **Self-hosting is a genuine differentiator** for this family: AdGuard Home + Synology keeps child DNS data on-premise, unlike every SaaS suite in the table.
5. **Category risk is real but not disqualifying.** Consolidation (Qustodio/Screen Time Labs) and exits (OurPact) show that "earn minutes" is hard to monetise as a standalone app; it is more plausible as a layer over first-party enforcement.
6. **Cost shape favours a custom control plane at 5–7 devices**: per-seat suites scale with devices, a self-hosted wallet does not.

---

## 11. What would change this verdict

| Evidence that would change it | Which claim it would overturn |
|---|---|
| Any vendor publishing a documented, ToS-permitted family policy API (write access to screen-time rules) | Q2 becomes "integrate" rather than "build" |
| A product shipping a shared consumable balance across iOS *and* Windows | Q1 could become "partially yes" |
| Apple granting Family Controls entitlement plus a viable family distribution path | Q2's Apple row moves from CONDITIONAL to DOCUMENTED-for-this-family |
| Confirmed RU availability + local payment for a suite that covers iOS/Windows/macOS/TV | Q5 relaxes; buy-only becomes a viable fallback for non-core coverage |
| A console/TV vendor exposing per-session time APIs | closes the largest remaining coverage hole (Workstream F/E) |
