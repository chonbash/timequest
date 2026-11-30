# 19 — Risk Register (consolidated)

**Status:** DRAFT
**Date:** 2026-11-30
**Note:** RSK-001…RSK-022 are defined in full in [13-security-feasibility.md](13-security-feasibility.md).
This file rolls them up with programme-level risks (RSK-023+) and states what each risk does to the
decision.

## 1. Risks that can change the decision

| ID | Risk | Likelihood | Impact | Would change | Owner of the evidence |
|---|---|---|---|---|---|
| RSK-023 | Apple refuses the Family Controls distribution entitlement, or approval takes months | M | H | iOS moves from automated to native-manual; Option E loses its strongest platform | OQ-007, entitlement request |
| RSK-008/009 | Child uses VPN / mobile data to escape network-layer control | M | M | Confirms network is secondary only — already assumed | NET-POC-005 |
| RSK-011 | Double spend across devices during offline windows | M | H | If unavoidable, the "single balance" promise becomes "single cap + per-device budgets" | TIME-POC-001..005, device PoCs |
| RSK-002/024 | Restrictions do not survive reboot / server outage | M | H | Undermines the daily loop; would force a different enforcement cadence | IOS/WIN/MAC-POC-006 |
| RSK-022 | Silent fail-open after an OS update | M | H | Product loses trust the first time a limit silently disappears | CAP-040 heartbeat |
| RSK-003 (Windows) | Child removes the agent | H | H | Windows enforcement collapses without a service ACL design | WIN-POC-009 |
| RSK-015 | Education farming pays a full session | H (measured) | M | Requires the daily education-credit cap before MVP ships | EDU-POC-004 |
| RSK-020/021 | Child data leak, or blocking schoolwork by mistake | L–M | H | Either ends the product's legitimacy in the household | SEC-POC-004, NET-POC-004 |

## 2. Programme risks (new)

| ID | Risk | Likelihood | Impact | Mitigation | Residual |
|---|---|---|---|---|---|
| RSK-025 | Microsoft removes the Family Safety app from Windows (announced Nov 2026, removal late 2027) — EVD-1104 | H (announced) | M | Do not depend on it; own agent is the plan either way | L for our design, H for any Option C built on FS |
| RSK-026 | TV/console stay manual forever, so daily life needs parent action | H | M | Session-owner record + "request time" flow; accept it, price it in UX | M |
| RSK-027 | Child perceives the system as surveillance and resists | M | H | Transparency, visible balance, no covert collection, child-visible rules | M |
| RSK-028 | Curriculum/content authoring is much more work than estimated | H | M | Start with 1–2 subjects, 100–300 items; licence a bank later | M |
| RSK-029 | Single-maintainer project: the parent is also the developer | H | M | Operational simplicity; documented runbooks; no exotic stack | M |
| RSK-030 | Scope creep into "full MDM for the family" | M | H | MDM recorded as UNSUPPORTED for a household; keep it out of MVP | L |
| RSK-031 | Legal basis for processing a 12-year-old's data unresolved | M | H | Legal review before MVP (`OQ-001`); data minimisation by design | M |
| RSK-032 | macOS work yields nothing (Catalyst shields do not cover Mac apps) | M | L | Treat macOS as P1; MAC-POC-001 decides before any build | L |

## 3. Risk → requirement → PoC trace

| Risk | Requirement it threatens | Deciding PoC |
|---|---|---|
| RSK-001 | REQ-024 | TIME-POC-003 (passed, logic), IOS/WIN/MAC-POC-006 |
| RSK-002 | REQ-021 | IOS-POC-006, WIN-POC-007, MAC-POC-006 |
| RSK-003 | REQ-057 | IOS-POC-007, WIN-POC-009 |
| RSK-011 | REQ-013/016/026 | TIME-POC-001/004 (passed), device PoCs |
| RSK-015 | REQ-039/043 | EDU-POC-004 (passed) |
| RSK-021 | REQ-060/069 | NET-POC-004/005 |
| RSK-022 | REQ-055/083 | CAP-040 design; no PoC yet |
| RSK-023 | REQ-090 | IOS-POC-009 |

## 4. Risks accepted by the study (explicit)

1. **Consoles and TV will not be automated.** Accepted as a scope boundary, not a bug.
2. **macOS may never be automated.** Accepted pending one experiment.
3. **A determined child can still find a path.** Accepted; the product promises bounded and detectable
   evasion, not impossibility.
4. **The parent will do some manual work daily.** Accepted for TV/console; minimised for iOS/Windows.

## 5. Risks the study cannot assess

- Legal exposure of the specific data model (`OQ-001`).
- Whether the children will accept the arrangement (`HYP-032`) — a household decision, not a technical
  one.
- Vendor policy changes after 2026-11-30 (Apple entitlement criteria, Microsoft servicing, Google TV
  feature availability).
