# Research Brief — shared conventions for Phase 0 subagents

**Date:** 2026-11-30
**Read this before producing a workstream report.**

## 1. Your job

You are an independent researcher for one workstream of the FCP/TimeQuest Phase 0 feasibility study.
Your output is evidence and a defensible platform verdict, not a product design. Do not choose a
technology stack, database, language, or cloud provider.

Read, at minimum:

- `README.md`
- `00-research-plan.md`
- `01-project-context.md`
- `02-open-questions.md`
- `03-requirements-catalog.md`
- `17-hypothesis-register.md`
- `18-poc-register.md`

## 2. Non-negotiable evidence rules

- Prefer primary sources: vendor documentation, API references, entitlement pages, official source
  code, release notes, official support articles.
- Every material claim gets an evidence ID from your allocated range.
- Record: URL, title, access date (`2026-11-30`), product/API version, exact section/symbol, claim
  supported, limitations.
- Do not invent APIs, endpoints, entitlements, parameters, or UI paths.
- A UI feature is not evidence of an API.
- A GitHub repo is not evidence of real-device success.
- A successful compile is not a runtime capability.
- DNS filtering is not application control.
- Internet-off is not game-time control.
- Power-off is not parental control.
- iOS and macOS are not interchangeable.
- Local blocking is not remote management.
- If evidence is missing, write `UNKNOWN`.
- Do not use marketing pages as sufficient proof. You may cite them only as product-positioning
  evidence, clearly labelled.

## 3. Status vocabulary

`VERIFIED` (real-device reproducible experiment), `DOCUMENTED`, `CONDITIONAL`, `PARTIAL`,
`UNOFFICIAL`, `UNSUPPORTED`, `UNKNOWN`.

Confidence: High / Medium / Low.

You cannot mark a capability `VERIFIED`: only the PoC owner can, after a real-device run. Desk
research maxes out at `DOCUMENTED` or `CONDITIONAL`.

## 4. ID allocation

| Workstream | Evidence range | PoC prefix | Report file |
|---|---|---|---|
| A Market | EVD-001…EVD-099 | — | `04-market-research.md` |
| B iOS | EVD-100…EVD-199 | IOS-POC-### | `05-ios-feasibility.md` |
| C Windows | EVD-200…EVD-299 | WIN-POC-### | `06-windows-feasibility.md` |
| D macOS | EVD-300…EVD-399 | MAC-POC-### | `07-macos-feasibility.md` |
| E Smart TV | EVD-400…EVD-499 | TV-POC-### | `08-smart-tv-feasibility.md` |
| F Consoles | EVD-500…EVD-599 | CON-POC-### | `09-console-feasibility.md` |
| G Network | EVD-600…EVD-699 | NET-POC-### | `10-network-feasibility.md` |
| H Time | EVD-700…EVD-799 | TIME-POC-### | `11-time-management-feasibility.md` |
| I AI Education | EVD-800…EVD-899 | EDU-POC-### | `12-ai-education-feasibility.md` |
| J Security | EVD-900…EVD-999 | SEC-POC-### | `13-security-feasibility.md` |
| K Deployment | EVD-1000…EVD-1099 | DEP-POC-### | `14-deployment-feasibility.md` |

Do not reuse IDs outside your range. Do not edit other workstreams' files.

## 5. Required report structure

1. **Header** — workstream, status, date, scope, researcher role.
2. **Executive verdict** — table of key questions with status/confidence and one-line answer.
3. **Mechanism map** — what official mechanisms exist, what they can and cannot do.
4. **Requirement answers** — go through the workstream's questions and relevant `REQ-###`.
5. **Platform/edition/region branches** — where the answer depends on unknown hardware/account.
6. **PoC specifications** — table plus detailed specs for each PoC. If blocked, state the exact
   missing precondition; do not fabricate results.
7. **Bypass and failure modes** — concrete, not generic.
8. **Evidence register** — table of EVD IDs.
9. **Limitations / UNKNOWNs** — what could not be established.
10. **Implications for build/buy/integrate** — what this means for the decision, without choosing
    the final architecture.
11. **What would change this verdict** — specific evidence or experiment.

## 6. PoC specification fields

Every PoC must state:

- ID, hypothesis, linked requirements.
- Target device/OS and version.
- Preconditions, permissions, entitlements.
- Hardware, accounts, licences.
- APIs/mechanisms.
- Minimal implementation.
- Experiment procedure.
- Expected result.
- Success and failure criteria.
- Negative/abuse scenarios.
- Reproduction steps.
- Actual result or `BLOCKED` reason.
- Evidence paths.
- Limitations.
- Impact on architecture/decision.

## 7. Writing rules

- Be concise but specific. Prefer exact names, versions, and sections over general prose.
- Separate **fact**, **interpretation**, and **recommendation**.
- Mark assumptions explicitly.
- Do not claim "impossible" without evidence; use `UNSUPPORTED` or `UNKNOWN`.
- Do not claim "secure" or "bypass-proof"; state the threat and residual risk.
- Do not recommend a specific vendor without comparing at least the declared alternatives.
- Do not write production code.
- Do not modify `_bmad/`, `apps/`, `packages/`, `infrastructure/`, or other workstream files.
- If a claim is time-sensitive, state the version and access date.
- If sources conflict, report both and explain the conflict.

## 8. Output

Write only your assigned report file (and, if needed, a source-notes file under
`research/evidence/notes/` with your workstream name). Return a short summary to the research lead:
key verdicts, blockers, evidence gaps, and recommended P0 changes.

## 9. Environment constraints

No real iOS/Windows/TV/console hardware is attached to the research workstation. Do not pretend to
run device experiments. If you have no device, mark PoCs `BLOCKED` and focus on documentary evidence.
Local logic tests are allowed and must be labelled `LOGIC-ONLY`.
