# TIME-POC — reference time-wallet and lease model

**Status:** PASSED (logic-only) — see `../../feasibility/poc-results/time-poc-results.json`
**Date:** 2026-11-30
**Covers:** TIME-POC-001…005, SEC-POC-002

## What this proves

The accounting and offline-expiry rules of the central-wallet model can be implemented without
negative balances, double payment, double spend, or unbounded unlock. It does **not** prove that any
device can enforce them — that requires the platform PoCs.

| Case | Result |
|---|---|
| 8 threads × 40 reservation attempts against a 300 s balance | PASS — 1 accepted, 319 rejected, balance 240, no oversubscription |
| Same `completion_id` credited from 8 threads | PASS — 400 replays rejected, exactly 120 s credited |
| Unused reservation refunded once | PASS — 600 s held, 240 s used, balance 1560 |
| Client over-reports usage (9999 s) | PASS — clamped to the lease budget, no time minted |
| Daily cap with held reservations | PASS — second lease rejected |
| Wall-clock rollback | PASS — DENY `clock-rollback`, later legitimate time still allowed |
| Forward clock jump | PASS — DENY `expired-wall` (fail-closed) |
| Wall clock frozen, monotonic advancing | PASS — DENY `budget-exhausted` |
| Lease longer than the offline check-in window | PASS — DENY `offline-bound` |
| Reboot combined with clock rollback | PASS — DENY |
| Revocation | PASS — lease invalid, unused time refunded once |
| Concurrency limit | PASS — second concurrent lease rejected |
| Lease bound to child + device | PASS — cross-child and cross-device use rejected |
| Server outage | PASS — lease expires on schedule, no new time can be minted |
| 200 randomised clock-walk trials | PASS — 0 allows past a hard bound |
| Receipt replay / forgery / cross-child / amount tampering | PASS — all rejected |

## Model in one paragraph

Server keeps an append-only ledger. Issuing a lease **reserves** seconds (debit); settling posts
actual usage and refunds the whole reservation (`usage = used`, so the balance never double-debits).
The device stores only the lease, its absolute expiry, a boot id and the highest wall time it has
seen; it may shorten the server's window but never lengthen it. Local enforcement uses
`max(wall_clock, monotonic_elapsed)` and denies on rollback, forward jump, budget exhaustion and
offline-window exhaustion. The device cannot mint time; it can only stop earlier.

## Reproduce

```bash
cd research/poc/time-management
python3 run_time_pocs.py --json ../../feasibility/poc-results/time-poc-results.json
```

Python 3.9+, stdlib only, no network, no credentials. Deterministic seed `20261130`.

## Known limitations (do not over-read this result)

1. `LOGIC-ONLY`: no platform enforcer exists yet, so this says nothing about whether iOS, Windows,
   macOS, TV or console can implement `DeviceEnforcer`.
2. The daily cap counts held reservations without day-boundary splitting; a lease that crosses
   midnight is attributed to its issue day.
3. Server clock is assumed monotonic and trustworthy; clock sync/fencing between control-plane
   replicas is out of scope here.
4. `forfeit` (expired reservation) is balance-neutral by design: unused time is never returned after
   expiry. If the product wants a refund policy, it must be a separate, audited operation.
5. Monotonic clock availability and tamper-resistance differ per platform; `boot_id` and
   `max_seen_wall` rely on storage that a standard user cannot edit — verified per platform only in
   device PoCs.
