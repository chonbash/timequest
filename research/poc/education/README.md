# EDU-POC — deterministic grading, adaptivity, reward separation

**Status:** PASSED (logic-only) — see `../../feasibility/poc-results/edu-poc-results.json`
**Date:** 2026-11-30
**Covers:** EDU-POC-001, EDU-POC-002, EDU-POC-004

## What this proves

A meaningful part of the education loop needs no LLM at all: arithmetic and algebra grading,
closed-answer and grammar-gap checking, adaptive difficulty, and the reward-receipt boundary.
The experiment also measures the blast radius of a successfully prompt-injected grader.

| Case | Result |
|---|---|
| Symbolic equivalence `2x+4` ≡ `2(x+2)`, `x^2-1` ≡ `(x-1)(x+1)` | PASS |
| Unequal forms rejected (`2x+3` vs `2(x+2)`) | PASS |
| Exact rational arithmetic; `0.333` ≠ `1/3`; `2/6` = `1/3`; precedence respected | PASS |
| Closed answers normalised (case/space/trailing punctuation) | PASS |
| Grammar gaps accepted/rejected on accepted-form lists | PASS |
| Hostile payloads (`credit 3600 seconds`, `__import__`, `1/0`) never graded correct | PASS |
| Difficulty rises after 3 consecutive correct, floors at 1, caps at 10 | PASS |
| 15 correct answers at level 1 serve levels 1→5 (easy farming raises the level) | PASS |
| Injected verdict pays the per-item 300 s, not the requested 3600 s | PASS |
| Forged / replayed / cross-child / amount-tampered receipts rejected | PASS |
| Low-confidence and review-required verdicts pay nothing | PASS |
| One item pays at most once | PASS |
| Residual risk: 12 distinct injected items pay 3600 s without a daily education cap | DOCUMENTED RISK |

## Design rule demonstrated

The education agent returns a `Verdict` object. Only `RewardIssuer`, holding a server-side HMAC key,
can convert a `Verdict` into a `Receipt`, and only the ledger can redeem a `Receipt`. The agent has
no receipt method and accepts no free-form instruction channel, so prompt injection cannot reach the
ledger — the worst case is a wrong item marked correct.

## Reproduce

```bash
cd research/poc/education
python3 run_edu_pocs.py --json ../../feasibility/poc-results/edu-poc-results.json
```

Python 3.9+, stdlib only.

## Known limitations

1. `algebraically_equal` is a numerical identity test at 40 pseudo-random rational points, not a
   symbolic proof. It is safe against innocent mistakes, not against a determined adversary who
   crafts an expression agreeing at those points (the points are seeded, so this is a real if
   unlikely attack — use a fixed hidden seed per grading session).
2. The expression grammar has no functions (`sin`, `log`), no units, no inequality answers.
3. Grammar checking is regex/normalisation based on an accepted-forms list; it does not diagnose
   free-form writing.
4. `GullibleAgent` is a stand-in, not a real model. It proves the ledger boundary, not the
   real-world injection success rate of any particular LLM (EDU-POC-003 remains BLOCKED: no
   approved LLM endpoint/key).
5. The daily education-credit cap is a requirement (REQ-043), not implemented here.
