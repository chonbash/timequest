# 00 — Research Plan

**Status:** DRAFT (Gate 0 package)
**Date:** 2026-11-30
**Owner:** research lead
**Decision owner:** project owner

## 1. Research question

Can the FCP product concept — a single, centrally managed entertainment-time balance that is topped
up by verified educational work and enforced across the family's iPhone, Windows, MacBook, Smart TV,
and gaming console fleet — be implemented using supported mechanisms, at acceptable cost and risk,
or is a different product/scope/buy decision required?

Sub-questions:

1. Which requirements can be met by each target platform's official mechanisms?
2. Which requirements need a custom agent, and which need unofficial mechanisms?
3. Which requirements are impossible or only partially enforceable, and what residual risk remains?
4. Can a single time wallet be enforced without double-spend, negative balance, or indefinite unlock?
5. Is a ready-made product sufficient, or is a custom educational/control layer justified?
6. What is the smallest MVP that preserves the product's core value?
7. What must be verified on real hardware before a GO decision?

## 2. Scope

### In scope

- Market landscape and capability comparison of ready products.
- Official APIs/SDKs/entitlements for iOS/iPadOS, Windows 10/11, macOS, Smart TV platforms,
  PlayStation/Xbox/Nintendo, and home-network control.
- Unified time-accounting models and invariants.
- AI-assisted education, answer verification, reward separation, child-safety risks.
- Security/privacy threat model for a domestic deployment with a motivated child.
- Deployment on the existing Synology/Docker Compose/Nginx infrastructure.
- Build vs Buy vs Integrate options and a reduced-scope option.
- Reproducible PoCs where hardware, accounts, and permission exist.

### Out of scope

- Production implementation, production credentials, app-store submission.
- Final architecture, programming language, database, or cloud-provider selection.
- Legal advice; jurisdiction-specific legal conclusions are flagged for qualified review.
- Covert surveillance, interception of communications, keylogging, screen recording.
- Guaranteed bypass-proof control; the study explicitly avoids absolute claims.
- Detailed UX design, pricing strategy, marketing.

## 3. Method

1. **Repository and environment recon.** Record actual repo layout, BMAD version, toolchain,
   signing identities, attached devices, and network access.
2. **Context freeze.** Separate known facts, explicit assumptions (`ASM-###`), and open questions
   (`OQ-###`). Do not invent device models, OS versions, accounts, or router capabilities.
3. **Requirements catalogue.** Derive `REQ-###` from the product concept, with acceptance criteria and
   a capability mapping (`CAP-###`).
4. **Hypothesis register.** Classify by decision impact: P0 (product viability), P1 (coverage),
   P2 (optimisation). Record falsification criteria.
5. **Parallel desk research.** One independent researcher per workstream, using primary sources:
   vendor documentation, API references, entitlement pages, official source code, release notes,
   issue trackers. Secondary sources only as supporting evidence.
6. **Evidence register.** Every material claim gets an `EVD-###` with URL, title, access date,
   product/API version, section, supported claim, and applicability limits.
7. **Capability matrix.** Each REQ × platform/mechanism cell gets a status, confidence, and evidence.
8. **PoC design and execution.** P0 first. Real-device PoCs only with owner permission. If hardware
   is absent, the PoC is `BLOCKED`, not `PASSED`. Mocks/emulators can test logic only.
9. **Independent review.** A reviewer who did not write the reports looks for unsupported claims,
   false positives, platform constraints that break the scenario, and premature decisions.
10. **Decision and handover.** Compare alternatives, define MVP boundaries and residual risks,
    obtain owner decisions, and package results for BMAD without starting BMAD automatically.

## 4. Evidence rules

Priority of sources:

1. Official vendor documentation.
2. Official API/SDK references and entitlement pages.
3. Official source code and official samples.
4. Official release notes / support articles.
5. Third-party open-source source code.
6. Issue trackers and pull requests.
7. Independent technical studies.
8. Reproducible experiments.
9. User reports (supporting only, never sufficient).

Every `EVD` must record:

- URL and title.
- Access date (2026-11-30 unless stated).
- Product/API/framework version or OS version covered.
- Exact section/anchor or symbol.
- Claim supported.
- Limitations: region, account type, edition, entitlement, device class.
- Source tier (1–9).

Rules:

- A UI feature is not evidence of an API.
- A GitHub repository is not evidence that the approach works on a real device.
- A successful compile is not evidence of runtime capability.
- DNS filtering is not application control.
- Internet-off is not game-time control.
- Device power-off is not parental control.
- iOS and macOS capabilities are not assumed identical.
- Local blocking is not evidence of remote management.
- No invented APIs, endpoints, parameters, or entitlement names.
- If evidence is missing: `UNKNOWN`.

## 5. Workstreams and independence

| WS | Role | Output | Independent? |
|---|---|---|---|
| A | Market Research Analyst | 04-market-research.md | Yes |
| B | Apple Platform Researcher (iOS) | 05-ios-feasibility.md | Yes |
| C | Windows Platform Researcher | 06-windows-feasibility.md | Yes |
| D | macOS Platform Researcher | 07-macos-feasibility.md | Yes (not derived from iOS) |
| E | Smart TV Researcher | 08-smart-tv-feasibility.md | Yes |
| F | Gaming Console Researcher | 09-console-feasibility.md | Yes |
| G | Network Control Researcher | 10-network-feasibility.md | Yes |
| H | Time Management Researcher | 11-time-management-feasibility.md | Yes, after requirements |
| I | AI Education Researcher | 12-ai-education-feasibility.md | Yes |
| J | Security Researcher | 13-security-feasibility.md | Yes |
| K | Deployment Researcher | 14-deployment-feasibility.md | Yes |
| — | Independent Technical Reviewer | 21-independent-review.md | Must not author WS reports |

Independence rules:

- Each researcher forms their own conclusions and evidence register section.
- Researchers must not copy another workstream's status into their own platform.
- The reviewer must actively search for counterexamples, not summarise.
- If independent agents are unavailable, the limitation is stated; independence is not simulated.

## 6. Platform status policy

A platform capability is `VERIFIED` only if:

1. The experiment runs on the actual target OS/device class (not a simulator/emulator).
2. The required entitlement/account/permission is present.
3. The experiment is reproducible from the committed PoC.
4. Raw artefacts (logs, screenshots, measurements) are stored in `poc-results/`.
5. Negative and failure cases are exercised.

Otherwise the maximum status is `DOCUMENTED`, `CONDITIONAL`, `PARTIAL`, `UNOFFICIAL`, `UNSUPPORTED`,
or `UNKNOWN`.

## 7. P0 hypotheses (initial)

- HYP-001 iOS can shield selected apps/domains and clear the shield under app control.
- HYP-002 iOS can re-shield automatically at lease expiry without the child opening the app.
- HYP-003 iOS policy can be changed from a server without a guaranteed foreground app launch.
- HYP-004 iOS can be installed on family devices for sustained use without public App Store release.
- HYP-005 iOS usage data can reach the central server with useful granularity.
- HYP-006 iOS child cannot trivially remove/revoke the control.
- HYP-007 Windows can enforce app/game limits offline on a standard user, across relevant editions.
- HYP-008 Windows can measure active use and stop entertainment safely.
- HYP-009 macOS can enforce app/web limits without MDM or unsupported mechanisms.
- HYP-010 Smart TV/console can be controlled programmatically per user via official APIs.
- HYP-011 A central wallet can be enforced across devices with bounded offline leases.
- HYP-012 Network control can be primary enforcement.
- HYP-013 Education reward can be verified and separated from balance changes.
- HYP-014 A ready product can satisfy the full concept.

P0 list is provisional until Gate 1; changes must be recorded in the hypothesis register.

## 8. PoC execution policy

- P0 PoCs first.
- PoC code is isolated under `research/poc/`, never under `apps/`.
- Each PoC has a README, pinned dependencies, run instructions, success/failure criteria, and
  negative scenarios.
- No real credentials in the repo.
- Real-device testing only with owner permission and informed consent of the family member using
  the device. The child's dignity and privacy are design constraints, not afterthoughts.
- Mock/emulator results are labelled `LOGIC-ONLY` and cannot promote platform capability.
- A PoC that cannot run gets `BLOCKED` with the concrete missing precondition, not a fabricated result.

## 9. Decision framework

Hard constraints (any failure can exclude an option regardless of score):

- HC-1: No covert surveillance, keylogging, screen recording, or interception of communications.
- HC-2: No reliance on an unofficial API as the sole enforcement path for a P0 requirement.
- HC-3: No indefinite unlock on server/network loss.
- HC-4: No negative balance or double payment.
- HC-5: Emergency communication and educational access remain available.
- HC-6: Installation/distribution must be lawful and sustainable for the intended users.
- HC-7: Child data minimisation and parental consent must be satisfiable.
- HC-8: The solution must not require rooting/jailbreaking or disabling platform security.

Weighted criteria (to be finalised before scoring):

| Criterion | Weight (provisional) | Rationale |
|---|---:|---|
| Coverage of P0 requirements | 25% | Core viability |
| Automation / manual burden | 15% | Daily usability |
| Robustness / bypass resistance | 15% | Child is a motivated insider |
| Privacy / safety / legal | 15% | Non-negotiable direction, but scored for quality |
| Development effort | 10% | Time to MVP |
| Operating cost / TCO | 8% | Family budget |
| Maintainability / vendor-change risk | 7% | Long-lived domestic system |
| UX quality | 5% | Child and parent adoption |

Weights are provisional and must be approved by the owner before the final decision.

## 10. Deliverables and gates

- Gate 0: context, repo recon, OQ, REQ, HYP, PoC plan, evidence rules → this package.
- Gate 1: market + all platform desk research + evidence register + preliminary capability matrix.
- Gate 2: P0 PoCs executed where possible, blocked ones explicitly marked, negative cases exercised.
- Gate 3: independent review, contradictions resolved or accepted.
- Gate 4: build/buy/integrate comparison, residual risks, MVP boundary, recommendation, owner decision.

## 11. Initial schedule (effort ranges, not promises)

| Stage | Effort range | Dependency |
|---|---:|---|
| Gate 0 package | 0.5–1 day | None |
| Desk research (parallel) | 2–4 days | Network, docs |
| Evidence/capability synthesis | 1–2 days | Desk research |
| P0 PoCs (iOS/Windows/macOS) | 3–10 days | Hardware, accounts, entitlements, owner consent |
| TV/console PoCs | 2–6 days | Exact models, accounts |
| Time-model PoC (logic) | 0.5–1 day | None |
| Independent review | 1–2 days | Draft reports |
| Decision + handover | 1 day | Review, owner decisions |

These are research-effort ranges, not a production estimate.

## 12. Stop / escalate conditions

Escalate to the owner when:

- A P0 hypothesis requires a purchase, account, entitlement, or physical access.
- A legal/privacy question needs qualified advice.
- The evidence supports a PIVOT/BUY/NO-GO direction.
- Two primary sources contradict each other on a P0 capability.
- A PoC would require risky changes to a family device or account.

Do not stop the whole study for one missing device parameter. Continue independent workstreams.
