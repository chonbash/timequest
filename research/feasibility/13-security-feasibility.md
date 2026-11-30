# 13 — Security, Privacy and Safety

**Workstream:** J — Security
**Status:** DESK RESEARCH + LOGIC PoC / DEVICE PoCs BLOCKED
**Date:** 2026-11-30
**Researcher role:** Security Researcher
**Evidence range:** EVD-900…EVD-949 (this report uses EVD-900…EVD-906 plus platform reports and PoC artefacts)

**Threat model assumption (explicit).** The adversary is a motivated 15-year-old insider with normal
technical curiosity, physical access to their own devices, and the ability to search the internet. The
adversary is **not** a criminal, not a state actor, and is not expected to break platform security,
jailbreak, or attack the household network. Any control that requires defeating OS security is out of
scope by `HC-8`.

**Jurisdiction.** UNKNOWN (likely Russia). No legal conclusion is asserted; consent, retention and
cross-border transfer require qualified review (`OQ-001`, REQ-078).

Scales: likelihood H/M/L (chance a motivated child tries and succeeds), impact H/M/L (effect on the
product's core promise).

---

## 1. Threat model

Each row is a scenario, not a category. `Mitigation` names the mechanism; `Limitation` states where it
stops working; `Verify` names the experiment that would settle it.

| ID | Scenario | Preconditions | Impact | Likelihood | Mitigation | Limitation | Residual | Verify |
|---|---|---|---|---|---|---|---|---|
| RSK-001 | Child changes system clock to extend a session | Standard user can set time zone/clock unless restricted | H (unbounded time) | M | Lease expiry in absolute server time + monotonic bound + rollback detection (TIME-POC-003 passed) | Monotonic clock resets on reboot; persistence of `max_seen` depends on storage the child cannot write — unproven per platform | L on platforms with a protected store; M if the store is user-writable | TIME-POC-003 (logic, passed); IOS/WIN/MAC-POC-006 on device |
| RSK-002 | Child reboots to clear restrictions | Physical access | H | M | Restrictions stored as OS policy, not process state (iOS shields, Windows policy, Screen Time) | Unproven on iOS/Windows without a device | L–M | IOS-POC-006, WIN-POC-007, MAC-POC-006 |
| RSK-003 | Child deletes the control app | iOS child account / Windows standard user | H | H (iOS), M (Windows) | Apple: authorized app cannot be deleted by a child; cannot sign out of iCloud (EVD-900) | Windows has no equivalent: an installed agent is removable unless a service + ACL holds it | L (iOS), M–H (Windows) | IOS-POC-007, WIN-POC-009 |
| RSK-004 | Child stops/disables the service | Windows admin or service ACL gap | H | M | Service running as SYSTEM, restrictive DACL, tamper detection + parent alert | A local administrator can always stop it; standard user should not — unverified | M | WIN-POC-009 |
| RSK-005 | Child revokes permissions | iOS Screen Time authorization, macOS TCC | H | M | Child-account authorization is parent-controlled on iOS | macOS TCC is user-revocable; revocation must be detected and reported, not prevented | L (iOS), H (macOS custom agent) | IOS-POC-007, MAC-POC-007 |
| RSK-006 | Child uses another browser | Any desktop/phone | M | H | Native web filters + policy; on iOS only Safari + `STWebpageController` browsers are shielded | Chrome/Firefox with DoH bypass; Windows Edge-only filtering | M–H | WIN-POC-004, NET-POC-002 |
| RSK-007 | Child uses a third-party client / front-end for YouTube | Mobile/desktop | M | M | App-level shielding covers installed apps by token; domain blocking covers known hosts | New front-ends and web wrappers appear faster than blocklists | M | IOS-POC-001 variant |
| RSK-008 | Child uses a VPN | Any device | H (bypasses network layer) | M | App/OS-level enforcement unaffected by VPN; network layer loses visibility | On platforms where only the network layer works (TV), VPN/proxy on another device defeats it | M | NET-POC-005, SEC-POC-001 |
| RSK-009 | Child tethers to mobile data | Phone with data plan | H for network-only controls | M | Device-level enforcement still applies; mobile-data on the controlled device bypasses DNS | TV/console cannot be protected by home DNS when tethered | M | SEC-POC-001 |
| RSK-010 | Child uses a guest or adult profile | Shared TV/console/PC | H | M | Per-profile policies; PIN-gated profile lock (Google TV, consoles) | Nintendo limits are per-console, not per-user; a parent profile is not limited | M–H on Nintendo | CON-POC-005, TV-POC-005 |
| RSK-011 | Simultaneous use of several devices | Two devices, one balance | H (double spend) | M | Reservations + concurrency limit (TIME-POC-001/004 passed) | Requires every device to be online or lease-bounded; TV/console manual sessions cannot reserve | L (automated), M (mixed) | TIME-POC-001/004; device PoCs |
| RSK-012 | Offline content (downloaded video, disc game) | Airplane mode / no network | M | M | App-level block covers the player app itself; console disc play is untestable | Network-only control cannot see offline playback | M | WIN-POC-005, CON-POC-004 |
| RSK-013 | Replay of a successful education result | Network capture or client tampering | H | L–M | Idempotent completion id, HMAC receipt, one receipt per item (SEC-POC-002 passed) | If the client caches receipts, a stolen receipt for an unused item is still valid once | L | SEC-POC-002 (passed) |
| RSK-014 | Ledger manipulation from the client | Child's device is untrusted | H | M | Client never writes balance; server recomputes from the append-only ledger | Server compromise is a different risk (RSK-018) | L | TIME-POC-001..005 |
| RSK-015 | Prompt injection against the education agent | Child controls the answer field | M (bounded time) | H | Receipt boundary; per-item cap; confidence gate (EDU-POC-004 passed) | Many-item farming pays a full session without a daily credit cap | M until REQ-043 implemented | EDU-POC-004 (passed) |
| RSK-016 | Parent account compromise (phishing, reused password, session theft) | Parent uses one password | H | M | MFA/passkey, session revocation, anomaly alerts, least privilege (REQ-002/075) | A phished parent can grant unlimited time; nothing prevents that by design | M | SEC-POC-004 review |
| RSK-017 | Parent device stolen/unlocked | Physical | H | L | Remote session revoke, device-bound trust, re-auth for sensitive actions | Offline stolen device with an unlocked session | L–M | SEC-POC-004 |
| RSK-018 | Home server compromise | Exposed NAS, weak credentials, unpatched image | H (all data, all policy) | M | No inbound exposure (tunnel), TLS, least privilege, secret store, backups, prompt patching | A compromised control plane can unlock everything; a household has no SOC | M | DEP-POC-001/002 |
| RSK-019 | External service outage (LLM, DNS, push) | Provider incident | M | M | Degrade to deterministic item bank; cached policy; no unbounded unlock | Education stops if content is API-only; push-dependent revocation is delayed | L–M | TIME-POC-005, DEP-POC-002 |
| RSK-020 | Child data leak | Logs, backups, API payloads | H (dignity, legal) | L–M | Data minimisation, no content logging, pseudonymous ids, retention limits, encryption at rest | Backups are the usual leak path; must be encrypted and pruned | M | SEC-POC-004 review |
| RSK-021 | Blocking education/communication by mistake | Over-broad list, DNS false positive | H (schoolwork, safety) | M | Separate allowlists, fail-open for allowlisted categories, parent-visible log, quick override | DNS blocking of shared CDN domains can break unrelated services | M | NET-POC-004/005 |
| RSK-022 | Silent fail-open after OS update | TCC reset, agent broken by upgrade, shield not reapplied | H (limits vanish, nobody notices) | M | Heartbeat + "enforcement health" state + parent alert on missing check-in; visible child-side status | Requires the device to reach the server to report its own failure | M | WIN-POC-007, MAC-POC-008 |

**Deliberately excluded scenarios** (out of scope, stated so they are not mistaken for solved): OS
reinstallation, booting from external media with firmware password absent, hardware tampering,
jailbreak, using a friend's device, and social engineering of the parent by phone.

---

## 2. Privacy assessment

| Data | Purpose | Sensitivity | Retention | Minimisation rule |
|---|---|---|---|---|
| Child id (pseudonymous) | Correlate balance, leases, receipts | Low | While account exists | No real name needed in the ledger |
| Age band (e.g. 12–14, 15–17) | Content level, policy defaults | Low | While account exists | Exact birth date not needed |
| Entertainment seconds used | The product's core function | Medium (behaviour) | Rolling 30–90 days, aggregated | Per-app detail only if the parent explicitly needs it |
| Education results | Reward gating, progression | Medium (ability) | While needed for review + 12 months | Store verdict + item id, not free-text answers |
| Device inventory | Policy targeting | Low | While device enrolled | Model/serial optional |
| Audit log (parent actions) | Accountability, dispute | Low–medium | 12 months | Actions and timestamps, not content |
| **Never:** keystrokes, screen capture, message content, microphone, camera, location history | — | — | — | Prohibited by `HC-1` / REQ-071 |

Requirements derived: data inventory published to the parent; export and deletion (`REQ-077`);
pseudonymous ids in analytics; no behavioural profiling for advertising (there is none); child-visible
explanation of what is recorded (`REQ-070`).

**Consent mechanics.** The parent consents as guardian; the child should see a plain-language summary
of what is measured and why. In Russia the statutory consent age for personal data is 14 (secondary
source, flagged for legal review) — for a 12-year-old the guardian's consent is the basis; for a
15-year-old a joint explanation is ethically required even where legally optional.

---

## 3. Safety requirements (non-negotiable)

1. **Emergency unlock always works**: parent can unlock any device within a bounded time, with audit and
   a visible child notification (`REQ-030`).
2. **Communication survives**: calls, messages and a defined contact list are never blocked by the
   entertainment policy (`REQ-059`). This is a child-safety requirement, not a convenience.
3. **Education survives**: school platforms, LMS, dictionaries, and the education module itself are
   never caught by an entertainment block (`REQ-060`). False positives here damage the product's
   legitimacy more than any bypass.
4. **Fail-safe direction is chosen per feature**: for *new time* the system fails closed (no update → no
   new allowance); for *revocation* it fails to "keep the last bounded lease" rather than unbounded
   unlock; for *education access* it fails open.
5. **No covert surveillance**, no keylogger, no screen recorder, no hidden mic/camera, no reading of
   private messages. A control system the child can see is the product; a spyware is a different,
   unacceptable product.
6. **Dignity**: the child can see their balance, their rules, and the reason for a block. No
   humiliation mechanics, no public leaderboards between siblings by default.

---

## 4. What remains bypassable (no absolute claims)

- Any device where the child holds administrator rights.
- macOS with a custom agent (observe/nag, not prevent).
- Smart TVs and consoles beyond their native per-profile limits; a parent profile is not limited.
- Network-only controls against VPN, mobile data, or IP-literal traffic.
- Any device the child can wipe or boot from external media without a firmware password.
- The education loop against a child using their own LLM to answer closed items (bounded by daily caps,
  not prevented).

The product promise must therefore be: **"the default path is controlled and visible, and evasions are
detectable or bounded"**, never "impossible to bypass".

---

## 5. Security-relevant facts this study could not verify

| Fact | Why it matters | Blocked on |
|---|---|---|
| Whether iOS shields survive reboot without app launch | RSK-002 | IOS-POC-006 (device + entitlement) |
| Whether Windows Family Safety limits apply offline | RSK-012 | WIN-POC-006 (Windows host) |
| Whether a standard user can stop the Windows service | RSK-004 | WIN-POC-009 |
| Whether Catalyst shields cover Mac apps | RSK-003/005 on macOS | MAC-POC-001 |
| Whether TV/console limits hold offline | RSK-012 | TV/CON PoCs |
| Whether DNS filtering can be made fail-closed safely | RSK-021 | NET-POC-004/005 |

---

## 6. Verdict

| Area | Status | Statement |
|---|---|---|
| Ledger and receipt integrity | `VERIFIED` (logic) | No negative balance, no double payment, no replay, no unbounded unlock in the model; 18/18 + 13/13 cases pass |
| Device-level tamper resistance | `CONDITIONAL` / `UNKNOWN` | Strong on iOS child accounts (documented anti-deletion); weak on Mac; Windows depends on service ACLs (unverified) |
| Privacy design | `CONDITIONAL` | Achievable with minimisation; legal basis unresolved (`OQ-001`) |
| Child safety invariants | `DOCUMENTED` | Achievable; must be tested as first-class features, not edge cases |
| Bypass resistance | `PARTIAL` | Bounded and detectable, not preventable — this is the honest product claim |

**Recommendation to the owner:** treat `RSK-001`, `RSK-003`, `RSK-011`, `RSK-015`, `RSK-021`, `RSK-022`
as the six that decide whether the product feels trustworthy in daily use; each has an assigned PoC.
