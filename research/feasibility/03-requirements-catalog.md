# 03 — Requirements Catalogue (preliminary)

**Status:** DRAFT
**Date:** 2026-11-30
**Source:** product brief (master prompt), derived requirements, explicit assumptions
**Rule:** These are feasibility requirements, not an approved PRD. They exist to test what is
technically possible. They will be re-written in BMAD only after the feasibility decision.

Priority:

- **P0** — without it the core product scenario fails.
- **P1** — needed for declared device coverage or acceptable daily use.
- **P2** — improves quality, cost, or operations.

Status of each requirement is assessed in [15-capability-matrix.md](15-capability-matrix.md). A
requirement is not "met" because a product UI shows a similar feature; the matrix uses evidence.

## A. Identity, accounts, enrollment

| ID | Requirement | Pri | Acceptance criterion | CAP |
|---|---|---|---|---|
| REQ-001 | Each child has a distinct profile with age, time zone, and guardian link. | P0 | Two children are never merged; age drives content and policy defaults. | CAP-001 |
| REQ-002 | Parent authenticates with strong authentication (password + second factor or passkey). | P0 | A password alone is insufficient to change policy or grant time. | CAP-001 |
| REQ-003 | Each controlled device is bound to a child and an owner. | P0 | A device cannot silently switch to another child's balance. | CAP-001, CAP-030 |
| REQ-004 | Enrollment is explicit, auditable, and reversible by the parent. | P0 | Parent can see, rename, and revoke every enrolled device. | CAP-001, CAP-025 |
| REQ-005 | Parent role is separated from child role; children cannot perform parent operations. | P0 | Child credentials cannot approve rewards, extend limits, or unenroll devices. | CAP-001 |
| REQ-006 | Shared devices (TV/console) support an explicit user-selection or session-owner mechanism. | P1 | The system knows which child's balance a shared session consumes, or marks it "family/shared". | CAP-030 |
| REQ-007 | Identity and policy work outside the home network. | P1 | A device on mobile data or another Wi-Fi can still receive policy. | CAP-014 |
| REQ-008 | Account/device recovery does not permanently lock out the parent or child. | P1 | Documented recovery path exists and is tested; emergency access preserved. | CAP-026 |

## B. Entertainment-time wallet and sessions

| ID | Requirement | Pri | Acceptance criterion | CAP |
|---|---|---|---|---|
| REQ-010 | Each child has a base daily entertainment allowance. | P0 | Allowance resets on a defined local day boundary; no manual reset needed. | CAP-015 |
| REQ-011 | Entertainment time is a single balance owned by the child, not by a device. | P0 | Time earned/consumed on one device is reflected on another within a defined sync bound. | CAP-015 |
| REQ-012 | Actual entertainment use consumes the balance. | P0 | Consumption is based on measured foreground/app use, not merely a policy being enabled. | CAP-005, CAP-015 |
| REQ-013 | Time is reserved/committed/released so concurrent sessions cannot overspend. | P0 | Two devices cannot both consume the last 5 minutes; a crash releases or expires the reservation. | CAP-016, CAP-029 |
| REQ-014 | Balance can never become negative. | P0 | Property test with concurrent debits and clock jumps never yields balance < 0. | CAP-029 |
| REQ-015 | The same educational completion cannot be paid twice. | P0 | Replayed completion ID is idempotent; ledger has one credit. | CAP-029 |
| REQ-016 | A lease issued for one child/device cannot be used by another. | P0 | Lease is bound to child, device, policy version, and expiry; mismatch is rejected. | CAP-016 |
| REQ-017 | Additional time can be earned by successful educational work. | P0 | Credit appears only after an independent verification result. | CAP-032, CAP-039 |
| REQ-018 | The child can activate earned time on a chosen device. | P0 | Activation requires an explicit child action on that device (or an approved automatic flow). | CAP-007 |
| REQ-019 | An activated session expires locally at its end time, even without server contact. | P0 | Device re-locks at expiry with the server unreachable. | CAP-009, CAP-010 |
| REQ-020 | Restriction is restored automatically after allowed time ends. | P0 | No parent action is required for normal expiry. | CAP-008 |
| REQ-021 | Enforcement survives reboot. | P0 | After reboot, the device is restricted unless a valid unexpired lease exists. | CAP-011 |
| REQ-022 | Offline enforcement is bounded by a maximum lease/staleness window. | P0 | Loss of connectivity cannot produce an indefinite unlock. | CAP-010, CAP-024 |
| REQ-023 | Central-server outage has a defined safe behaviour. | P0 | Default is deny-new-time / keep existing bounded lease; never silently unlimited. | CAP-024 |
| REQ-024 | Local clock changes cannot extend a lease beyond its server-issued bound. | P0 | Changing device time does not extend enforcement; monotonic/trusted time is used. | CAP-028 |
| REQ-025 | Parent can revoke an active lease. | P1 | Revocation takes effect within a stated bound when the device is reachable. | CAP-006, CAP-020 |
| REQ-026 | Parallel use of multiple devices is limited by policy. | P1 | At most N concurrent entertainment sessions per child, or total concurrent time is accounted. | CAP-016 |
| REQ-027 | An absolute daily entertainment cap cannot be exceeded on supported devices. | P1 | Earned time never pushes total beyond the configured hard cap. | CAP-015, CAP-024 |
| REQ-028 | Unused time return/rollover policy is explicit. | P2 | System can either expire or roll over unused earned time, per parent setting. | CAP-015 |
| REQ-029 | Parent can grant, reduce, or revoke time manually. | P0 | Manual action is audited and visible to the child. | CAP-020, CAP-025 |
| REQ-030 | Emergency unlock is available to the parent. | P0 | Parent can unlock a device for a bounded period, with audit and child notification. | CAP-026 |

## C. Education and reward

| ID | Requirement | Pri | Acceptance criterion | CAP |
|---|---|---|---|---|
| REQ-031 | Tasks match the child's age and current level. | P0 | Difficulty is selected from a profile; inappropriate content is rejected. | CAP-032 |
| REQ-032 | Initial level can be diagnosed. | P1 | A short diagnostic places the child without relying on self-report alone. | CAP-032 |
| REQ-033 | Difficulty adapts to performance. | P1 | Consecutive success/failure changes difficulty within configured bounds. | CAP-032 |
| REQ-034 | Closed questions and math are checked deterministically. | P0 | Answer checking does not depend solely on an LLM. | CAP-032 |
| REQ-035 | Open answers are checked against a rubric with a review path. | P1 | Low-confidence or disputed results can be reviewed; reward is not automatic on ambiguity. | CAP-032, CAP-039 |
| REQ-036 | Educational verdict is separated from balance mutation. | P0 | The LLM/education component cannot write the time ledger; a policy service validates a signed result. | CAP-032, CAP-029 |
| REQ-037 | Parent can review and reverse a disputed reward. | P1 | Reversal is idempotent and audited; no negative balance from a reversal without explicit rule. | CAP-039 |
| REQ-038 | Generated content is safe for children. | P0 | Age-inappropriate/unsafe output is blocked; no unmoderated open chat with strangers. | CAP-032 |
| REQ-039 | Education agent resists prompt injection and reward manipulation. | P0 | Child cannot make the agent mark a wrong answer correct or issue a reward receipt. | CAP-032, CAP-029 |
| REQ-040 | Voice/oral English is optional, not assumed. | P2 | If enabled, microphone use is explicit, visible, and consented. | CAP-032 |
| REQ-041 | Learning materials are licensed for use. | P1 | No unlicensed copyrighted content is redistributed. | CAP-035 |
| REQ-042 | Education data is minimised. | P0 | No more personal data than needed for level/reward; retention is bounded. | CAP-023 |
| REQ-043 | LLM/API cost is bounded per child/day. | P1 | Budget guard and fallback tasks exist. | CAP-034 |
| REQ-044 | Local LLM is optional, not required. | P2 | Architecture can work with external API; local model evaluated only if hardware permits. | CAP-033 |

## D. Platform enforcement

| ID | Requirement | Pri | Acceptance criterion | CAP |
|---|---|---|---|---|
| REQ-045 | iOS: block selected entertainment apps. | P0 | Selected app shows a shield and cannot be used normally. | CAP-002 |
| REQ-046 | iOS: block selected entertainment web domains in browsers. | P1 | Selected domains are shielded in Safari and cooperating browsers. | CAP-003 |
| REQ-047 | Windows: block selected entertainment apps. | P0 | Selected executable cannot run under the child's standard account. | CAP-002 |
| REQ-048 | Windows: block offline games. | P0 | A game with no network is still restricted. | CAP-004 |
| REQ-049 | macOS: block selected entertainment apps. | P1 | Selected app cannot be used during restricted time without MDM. | CAP-002 |
| REQ-050 | macOS: block entertainment web domains. | P2 | Selected domains are restricted in supported browsers. | CAP-003 |
| REQ-051 | Smart TV: restrict entertainment per child/session. | P1 | TV restriction is enforceable with a documented manual/automated path. | CAP-002, CAP-030 |
| REQ-052 | Console: restrict play time per child. | P1 | Console restriction is enforceable with a documented manual/automated path. | CAP-002, CAP-004 |
| REQ-053 | Running entertainment can be stopped/paused without corrupting user data where technically possible. | P1 | Preferred path is a graceful save/exit or policy-level block; force-kill is last resort and audited. | CAP-002 |
| REQ-054 | Actual entertainment usage is measured. | P0 | Foreground/active time is distinguished from process uptime where the platform allows. | CAP-005 |
| REQ-055 | Policy changes apply within a defined latency. | P1 | Stated target (e.g. seconds online, bounded offline) is met or documented as not met. | CAP-006 |
| REQ-056 | Control component resists casual tampering. | P1 | Child cannot stop/disable it through normal UI without parent authorization. | CAP-012, CAP-013 |
| REQ-057 | Control app cannot be trivially deleted by the child. | P1 | Deletion requires parent authorization or leaves enforcement intact. | CAP-012 |
| REQ-058 | Critical permissions cannot be revoked silently by the child. | P1 | Revocation is detected, reported, and has a defined fail-safe. | CAP-013 |
| REQ-059 | Communication/emergency functions remain available. | P0 | Allowlist cannot be blocked by entertainment policy. | CAP-019 |
| REQ-060 | Educational resources remain available during lockdown. | P0 | Education allowlist is independent of entertainment policy. | CAP-018 |
| REQ-061 | Bypass via VPN/mobile data is addressed or explicitly accepted as residual risk. | P1 | Threat model states what is preventable and what is not. | CAP-014 |
| REQ-062 | Alternative browser/client bypass is addressed. | P1 | At least one supported browser/domain path is controlled; alternatives are documented. | CAP-003 |
| REQ-063 | Guest/adult account switching is addressed. | P1 | Shared-device policy defines allowed accounts and detects switching where possible. | CAP-030 |
| REQ-064 | TV input/source switching does not trivially bypass control. | P2 | HDMI/antenna/other inputs are considered in the TV control design. | CAP-031 |

## E. Network control

| ID | Requirement | Pri | Acceptance criterion | CAP |
|---|---|---|---|---|
| REQ-065 | Network layer can enforce per-device internet policy as a secondary control. | P1 | A device can be cut off or category-filtered via router/DNS API. | CAP-002, CAP-003 |
| REQ-066 | Network policy is device-specific and reversible. | P1 | Wrong-device changes are detectable and revertible. | CAP-001, CAP-006 |
| REQ-067 | DNS/HTTPS/QUIC limitations are explicitly handled. | P1 | DoH/DoT/QUIC/VPN limits are documented; no false claim of app-level control. | CAP-003 |
| REQ-068 | Network statistics are available for monitoring. | P2 | Per-device DNS/flow data can be collected without content interception. | CAP-005 |
| REQ-069 | Network filtering protects education/communication from false positives. | P0 | Allowlist and fail-open/closed policy are explicit and tested. | CAP-018, CAP-019 |

## F. Security, privacy, safety

| ID | Requirement | Pri | Acceptance criterion | CAP |
|---|---|---|---|---|
| REQ-070 | Rules are transparent and visible to the child. | P0 | Child can see why a restriction exists and how to earn time. | CAP-027 |
| REQ-071 | No covert surveillance, keylogging, screen recording, camera/mic capture, or message interception. | P0 | Design and code review find none; only aggregate usage is collected. | CAP-023, CAP-027 |
| REQ-072 | Data collection is minimised. | P0 | Data inventory lists purpose, retention, and sensitivity; no "just in case" collection. | CAP-023 |
| REQ-073 | Credentials and tokens are stored securely. | P0 | No plaintext secrets in repo/DB; device keys protected by platform keystore. | CAP-023 |
| REQ-074 | Policy/reward actions are auditable. | P0 | Append-only audit of who changed what, when, and why. | CAP-025 |
| REQ-075 | Parent account compromise is mitigated. | P0 | MFA, session revocation, anomaly alerts, least privilege. | CAP-001 |
| REQ-076 | Home-server compromise is contained. | P1 | Device credentials can be revoked; no plaintext child data; network segmentation. | CAP-025 |
| REQ-077 | Data export and deletion are possible. | P1 | Parent can export/delete child data; deletion propagates to backups per policy. | CAP-038 |
| REQ-078 | Child-data processing is lawful in the confirmed jurisdiction. | P0 | Legal review confirms consent/basis, retention, and cross-border transfer. | CAP-035 |
| REQ-079 | No root/jailbreak or disabled platform security is required. | P0 | Supported installation only; bypass resistance is not "security defeat". | CAP-022 |

## G. Operations and distribution

| ID | Requirement | Pri | Acceptance criterion | CAP |
|---|---|---|---|---|
| REQ-080 | Runs on the existing Synology via Docker Compose, or a justified alternative. | P1 | Reproducible deployment with documented resources. | CAP-033 |
| REQ-081 | Secure remote access works without exposing the NAS directly. | P1 | TLS, authentication, least exposure; no raw port-forward of admin UI. | CAP-014, CAP-023 |
| REQ-082 | Backup and restore are defined and tested. | P1 | RPO/RTO stated; restore drill passes. | CAP-036 |
| REQ-083 | Monitoring and diagnostics exist without collecting child content. | P1 | Health, errors, policy delivery, and lease state are observable. | CAP-025 |
| REQ-084 | Secrets are managed outside the repo. | P0 | `.env.example` only; secret store/permissions documented. | CAP-023 |
| REQ-085 | Updates and rollback are safe for a family-operated system. | P1 | Versioned releases; migration/rollback tested. | CAP-033 |
| REQ-086 | Parent/child notifications are reliable enough for the workflow. | P1 | Push/email fallback; no missed critical expiry notice. | CAP-037 |
| REQ-087 | Operating cost is predictable and bounded. | P1 | Monthly range including Apple/LLM/hosting; no surprise per-use explosion. | CAP-034 |
| REQ-088 | Dependence on vendor APIs is monitored and degradable. | P1 | Each external dependency has owner, fallback, and change-detection plan. | CAP-035 |
| REQ-089 | Use of third-party services complies with their terms. | P0 | No unofficial API as sole P0 path; account-ban risk assessed. | CAP-035 |
| REQ-090 | iOS app can be installed and kept working on family devices lawfully. | P0 | Distribution path validated (Ad Hoc/TestFlight/App Store/other) with expiry understood. | CAP-022 |
| REQ-091 | Windows/macOS agent can be installed and updated by the parent. | P1 | Installer, signing, update path, and uninstall protection are defined. | CAP-022 |

## Traceability summary

- 90 requirements across 7 groups.
- Every requirement maps to one or more of CAP-001…CAP-039.
- P0 requirements concentrate in: wallet invariants, iOS app blocking, Windows app/offline-game
  blocking, safe outage behaviour, installability, education verification/reward separation,
  privacy/no-surveillance, and emergency/education access.

## Requirements likely to be re-scoped after evidence

These are intentionally flagged now, before research, to avoid post-hoc rationalisation:

- REQ-011 (single global balance) may become a global cap + per-device budgets if exact cross-device
  accounting is not enforceable on TV/console.
- REQ-020/REQ-019 (automatic expiry) may be limited to platforms with local scheduling.
- REQ-046/REQ-050 (web domain blocking) may be partial because of alternative browsers and DoH.
- REQ-051/REQ-052 (TV/console automation) may become manual/parent-approved flows.
- REQ-026/REQ-027 (concurrency/daily cap) may be enforceable only on a subset of devices.
- REQ-040 (voice) may be dropped from MVP.
- REQ-028 (rollover) is a product choice, not a technical requirement.
