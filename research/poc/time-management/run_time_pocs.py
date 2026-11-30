"""Runs TIME-POC-001..005 against the reference model and writes machine-readable results.

Usage:
    python3 run_time_pocs.py            # human-readable
    python3 run_time_pocs.py --json out.json
"""

from __future__ import annotations

import argparse
import json
import random
import sys
import threading
import time
import traceback
from typing import Callable, Dict, List

from wallet_model import (
    ALLOW,
    DENY,
    DeviceEnforcer,
    DevicePolicy,
    InvariantViolation,
    LeaseAuthority,
    LeaseRejected,
    ReplayRejected,
    RewardVerifier,
    Wallet,
)

T0 = 1_800_000_000.0  # fixed server epoch for determinism
DAY = "2026-11-30"

RESULTS: List[Dict[str, object]] = []


def case(poc: str, name: str, fn: Callable[[], None]) -> None:
    started = time.time()
    try:
        fn()
        RESULTS.append({"poc": poc, "case": name, "status": "PASS", "detail": "", "ms": int((time.time() - started) * 1000)})
        print(f"  PASS  {name}")
    except AssertionError as exc:
        RESULTS.append({"poc": poc, "case": name, "status": "FAIL", "detail": str(exc), "ms": int((time.time() - started) * 1000)})
        print(f"  FAIL  {name}: {exc}")
    except Exception:  # noqa: BLE001 - unexpected errors are also failures
        RESULTS.append({"poc": poc, "case": name, "status": "ERROR", "detail": traceback.format_exc(limit=3), "ms": 0})
        print(f"  ERROR {name}\n{traceback.format_exc(limit=3)}")


def fresh(balance: int = 3600, cap: int = 4 * 3600, max_offline: int = 900, max_conc: int = 1):
    w = Wallet(daily_cap_seconds=cap)
    if balance > 0:
        w.grant_daily_allowance("child-1", DAY, balance, T0)
    return w, LeaseAuthority(w, max_offline_seconds=max_offline, max_concurrent=max_conc)


# --------------------------------------------------------------------------
# TIME-POC-001 — no negative balance, no double spend under concurrency
# --------------------------------------------------------------------------

def poc001() -> None:
    print("TIME-POC-001: negative balance / double spend under concurrency")

    def concurrent_reservations() -> None:
        w, auth = fresh(balance=300)
        successes = []
        errors = []
        lock = threading.Lock()

        def worker(i: int) -> None:
            for _ in range(40):
                try:
                    lease = auth.issue("child-1", f"dev-{i}", 60, DAY, T0)
                    with lock:
                        successes.append(lease)
                except (InvariantViolation, LeaseRejected) as exc:
                    with lock:
                        errors.append(type(exc).__name__)

        threads = [threading.Thread(target=worker, args=(i,)) for i in range(8)]
        [t.start() for t in threads]
        [t.join() for t in threads]

        bal = w.balance("child-1")
        assert bal >= 0, f"balance went negative: {bal}"
        reserved = sum(l.budget for l in successes)
        assert reserved <= 300, f"oversubscribed: reserved {reserved} of 300"
        assert bal == 300 - reserved, f"ledger/balance mismatch: balance={bal} reserved={reserved}"
        print(f"        accepted={len(successes)} rejected={len(errors)} final_balance={bal}")

    def concurrent_education_credits() -> None:
        w, _ = fresh(balance=0, cap=10 ** 6)
        ok = []

        def worker() -> None:
            for _ in range(50):
                try:
                    w.credit_education("child-1", "completion-abc", 120, DAY, T0)
                    ok.append(1)
                except ReplayRejected:
                    pass

        threads = [threading.Thread(target=worker) for _ in range(8)]
        [t.start() for t in threads]
        [t.join() for t in threads]
        assert w.balance("child-1") == 120, f"double credit: balance={w.balance('child-1')}"
        print(f"        replays_rejected={len(ok)} credited=120")

    case("TIME-POC-001", "8 threads x 40 reservation attempts never oversubscribe 300s", concurrent_reservations)
    case("TIME-POC-001", "same completion_id credited once under 8-thread replay", concurrent_education_credits)


# --------------------------------------------------------------------------
# TIME-POC-002 — reservation / commit / release invariants
# --------------------------------------------------------------------------

def poc002() -> None:
    print("TIME-POC-002: reservation lifecycle")

    def unused_time_is_returned_once() -> None:
        w, auth = fresh(balance=1800)
        lease = auth.issue("child-1", "dev-a", 600, DAY, T0, ttl=600)
        assert w.balance("child-1") == 1200, "reservation not held"
        auth.settle(lease.lease_id, used=240, now=T0 + 250, day=DAY)
        assert w.balance("child-1") == 1560, f"expected 1800-240=1560, got {w.balance('child-1')}"
        assert w.consumed_on("child-1", DAY) == 240
        auth.settle(lease.lease_id, used=240, now=T0 + 260, day=DAY)  # duplicate report
        assert w.balance("child-1") == 1560, "duplicate settle double-refunded"
        print(f"        balance={w.balance('child-1')} consumed={w.consumed_on('child-1', DAY)}")

    def overuse_is_clamped_to_budget() -> None:
        w, auth = fresh(balance=600)
        lease = auth.issue("child-1", "dev-a", 300, DAY, T0, ttl=300)
        auth.settle(lease.lease_id, used=9999, now=T0 + 300, day=DAY)
        assert w.balance("child-1") == 300, f"client-reported overuse created time: {w.balance('child-1')}"

    def expired_reservation_never_creates_time() -> None:
        w, auth = fresh(balance=600)
        lease = auth.issue("child-1", "dev-a", 600, DAY, T0, ttl=600)
        before = w.balance("child-1")
        w.forfeit("child-1", lease.lease_id, DAY, T0 + 700)
        assert w.balance("child-1") == before, "forfeit changed the balance"
        assert w.balance("child-1") >= 0

    def daily_cap_blocks_reservation() -> None:
        w, auth = fresh(balance=4 * 3600, cap=3600, max_conc=4)
        auth.issue("child-1", "dev-a", 3000, DAY, T0, ttl=3000)
        try:
            auth.issue("child-1", "dev-b", 1200, DAY, T0, ttl=1200)
        except InvariantViolation as exc:
            assert "cap" in str(exc), f"unexpected rejection reason: {exc}"
            print("        cap enforced")
        else:
            raise AssertionError("daily cap not enforced")

    case("TIME-POC-002", "unused reservation refunded exactly once", unused_time_is_returned_once)
    case("TIME-POC-002", "client over-report cannot mint time", overuse_is_clamped_to_budget)
    case("TIME-POC-002", "expired reservation forfeit is balance-neutral", expired_reservation_never_creates_time)
    case("TIME-POC-002", "daily entertainment cap blocks further reservation", daily_cap_blocks_reservation)


# --------------------------------------------------------------------------
# TIME-POC-003 — clock tampering and offline bounds
# --------------------------------------------------------------------------

def poc003() -> None:
    print("TIME-POC-003: clock tamper and offline lease bounds")

    def rollback_denies() -> None:
        w, auth = fresh()
        lease = auth.issue("child-1", "dev-a", 600, DAY, T0, ttl=600)
        enf = DeviceEnforcer()
        enf.install(lease, T0, monotonic=1000.0)
        assert enf.evaluate(T0 + 300, 1300.0)[0] == ALLOW
        verdict, why = enf.evaluate(T0 - 3600, 1400.0)  # child sets clock back an hour
        assert verdict == DENY and why == "clock-rollback", f"rollback allowed: {verdict} {why}"
        verdict, why = enf.evaluate(T0 + 400, 1500.0)  # back to correct time afterwards
        assert verdict == ALLOW, f"false positive after rollback: {why}"
        print("        rollback denied, legitimate time still allowed")

    def forward_jump_fails_closed() -> None:
        w, auth = fresh()
        lease = auth.issue("child-1", "dev-a", 600, DAY, T0, ttl=600)
        enf = DeviceEnforcer()
        enf.install(lease, T0, monotonic=0.0)
        verdict, why = enf.evaluate(T0 + 10 ** 6, 10.0)
        assert verdict == DENY and why == "expired-wall", f"forward jump allowed: {verdict} {why}"

    def frozen_wall_clock_bounded_by_monotonic() -> None:
        w, auth = fresh()
        lease = auth.issue("child-1", "dev-a", 600, DAY, T0, ttl=600)
        enf = DeviceEnforcer()
        enf.install(lease, T0, monotonic=0.0)
        # Device keeps its wall clock pinned at issue time; monotonic still advances.
        verdict, why = enf.evaluate(T0 + 1, 700.0)
        assert verdict == DENY and why == "budget-exhausted", f"frozen clock exceeded budget: {verdict} {why}"

    def offline_bound_shorter_than_budget() -> None:
        w, auth = fresh(max_offline=300)
        lease = auth.issue("child-1", "dev-a", 3600, DAY, T0, ttl=3600)
        assert lease.max_offline == 300, "ttl not clamped to max_offline"
        enf = DeviceEnforcer()
        enf.install(lease, T0, monotonic=0.0)
        assert enf.evaluate(T0 + 200, 200.0)[0] == ALLOW
        verdict, why = enf.evaluate(T0 + 320, 320.0)
        assert verdict == DENY and why == "offline-bound", f"offline bound not enforced: {verdict} {why}"

    def reboot_with_rollback_denies() -> None:
        w, auth = fresh()
        lease = auth.issue("child-1", "dev-a", 600, DAY, T0, ttl=600)
        p = DevicePolicy()
        enf = DeviceEnforcer(p)
        enf.install(lease, T0 + 300, monotonic=300.0)
        enf.evaluate(T0 + 400, 400.0)  # max_seen_wall = T0+400
        rebooted = DeviceEnforcer(DevicePolicy(lease=lease, boot_id="new-boot",
                                              monotonic_at_grant=0.0, max_seen_wall=p.max_seen_wall))
        verdict, why = rebooted.evaluate(T0, 0.0)  # clock rolled back across reboot
        assert verdict == DENY and why == "clock-rollback", f"reboot rollback allowed: {verdict} {why}"

    case("TIME-POC-003", "wall-clock rollback is denied", rollback_denies)
    case("TIME-POC-003", "forward clock jump fails closed", forward_jump_fails_closed)
    case("TIME-POC-003", "frozen wall clock still hits monotonic budget", frozen_wall_clock_bounded_by_monotonic)
    case("TIME-POC-003", "lease length is clamped to max offline window", offline_bound_shorter_than_budget)
    case("TIME-POC-003", "reboot + clock rollback is denied", reboot_with_rollback_denies)


# --------------------------------------------------------------------------
# TIME-POC-004 — revocation and concurrency
# --------------------------------------------------------------------------

def poc004() -> None:
    print("TIME-POC-004: revocation and concurrency semantics")

    def revoke_blocks_and_settles_once() -> None:
        w, auth = fresh(balance=1200)
        lease = auth.issue("child-1", "dev-a", 600, DAY, T0, ttl=600)
        auth.revoke(lease.lease_id, now=T0 + 60)
        assert w.balance("child-1") == 1200, f"revoke did not refund: {w.balance('child-1')}"
        try:
            auth.validate_for(lease.lease_id, "child-1", "dev-a", T0 + 90)
        except LeaseRejected as exc:
            assert "revoked" in str(exc)
        else:
            raise AssertionError("revoked lease still valid")
        auth.settle(lease.lease_id, used=100, now=T0 + 120, day=DAY)
        assert w.balance("child-1") == 1200, "settle after revoke double-settled"

    def concurrency_limit() -> None:
        w, auth = fresh(balance=3600, max_conc=1)
        auth.issue("child-1", "dev-a", 300, DAY, T0, ttl=300)
        try:
            auth.issue("child-1", "dev-b", 300, DAY, T0, ttl=300)
        except LeaseRejected as exc:
            assert "concurrency" in str(exc)
        else:
            raise AssertionError("second concurrent lease accepted")

    def lease_is_bound_to_child_and_device() -> None:
        w, auth = fresh(balance=3600)
        lease = auth.issue("child-1", "dev-a", 300, DAY, T0, ttl=300)
        for child, device in (("child-2", "dev-a"), ("child-1", "dev-b")):
            try:
                auth.validate_for(lease.lease_id, child, device, T0 + 10)
            except LeaseRejected as exc:
                assert "another child/device" in str(exc), str(exc)
            else:
                raise AssertionError(f"lease shared with {child}/{device}")

    case("TIME-POC-004", "revocation refunds once and invalidates the lease", revoke_blocks_and_settles_once)
    case("TIME-POC-004", "concurrency limit enforced", concurrency_limit)
    case("TIME-POC-004", "lease bound to one child and one device", lease_is_bound_to_child_and_device)


# --------------------------------------------------------------------------
# TIME-POC-005 — server outage
# --------------------------------------------------------------------------

def poc005() -> None:
    print("TIME-POC-005: server outage behaviour")

    def outage_expires_and_stops() -> None:
        w, auth = fresh(balance=1800)
        lease = auth.issue("child-1", "dev-a", 600, DAY, T0, ttl=600)
        enf = DeviceEnforcer()
        enf.install(lease, T0, 0.0)
        assert enf.evaluate(T0 + 599, 599.0)[0] == ALLOW
        verdict, why = enf.evaluate(T0 + 601, 601.0)
        assert verdict == DENY and why == "expired-wall", f"outage allowed past expiry: {verdict} {why}"

    def no_new_time_without_server() -> None:
        w, auth = fresh(balance=1800)
        lease = auth.issue("child-1", "dev-a", 300, DAY, T0, ttl=300)
        enf = DeviceEnforcer()
        enf.install(lease, T0, 0.0)
        # Server unreachable: no new lease can be issued, so the device can only
        # count down. Past expiry it must deny.
        verdict, why = enf.evaluate(T0 + 400, 400.0)
        assert verdict == DENY and why == "expired-wall", f"{verdict} {why}"

    def property_random_clock_walk() -> None:
        """Random event sequences never allow past the wall or monotonic bound."""
        random.seed(20261130)
        violations = 0
        for _trial in range(200):
            w = Wallet(daily_cap_seconds=10 ** 6)
            w.grant_daily_allowance("c", DAY, 10 ** 6, T0)
            auth = LeaseAuthority(w, max_offline_seconds=600, max_concurrent=1)
            lease = auth.issue("c", "d", 300, DAY, T0, ttl=600)
            enf = DeviceEnforcer()
            enf.install(lease, T0, 0.0)
            wall, mono = T0, 0.0
            for _ in range(50):
                step = random.randint(-400, 60) if random.random() < 0.3 else random.randint(0, 40)
                wall += step
                mono += max(0, step) if random.random() < 0.8 else random.randint(0, 40)
                verdict, _why = enf.evaluate(wall, mono)
                if verdict == ALLOW and (wall >= lease.expires_at or mono >= lease.budget):
                    violations += 1
        assert violations == 0, f"{violations} allows past a hard bound in 200 trials"

    case("TIME-POC-005", "existing lease expires during outage", outage_expires_and_stops)
    case("TIME-POC-005", "no new time can be minted while server is down", no_new_time_without_server)
    case("TIME-POC-005", "200 random clock-walk trials stay within bound", property_random_clock_walk)


# --------------------------------------------------------------------------
# SEC-POC-002 (executed here: it is a property of the same model)
# --------------------------------------------------------------------------

def sec002() -> None:
    print("SEC-POC-002: replay and lease-boundary attacks")

    def forged_and_replayed_receipts() -> None:
        verifier = RewardVerifier(b"server-only-secret")
        sig = verifier.sign("c-1", "child-1", 300, "n-1")
        assert verifier.redeem("c-1", "child-1", 300, "n-1", sig) is True
        assert verifier.redeem("c-1", "child-1", 300, "n-1", sig) is False, "replay accepted"
        forged = "0" * 64
        assert verifier.redeem("c-2", "child-1", 300, "n-2", forged) is False, "forged receipt accepted"
        sig2 = verifier.sign("c-3", "child-1", 300, "n-3")
        assert verifier.redeem("c-3", "child-2", 300, "n-3", sig2) is False, "receipt not bound to child"
        assert verifier.redeem("c-3", "child-1", 9999, "n-3", sig2) is False, "amount not bound to receipt"

    case("SEC-POC-002", "receipts: replay, forgery, cross-child and amount tampering rejected", forged_and_replayed_receipts)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--json", default=None)
    args = ap.parse_args()

    print(f"TIME/SEC logic PoC — model v1, python {sys.version.split()[0]}")
    for fn in (poc001, poc002, poc003, poc004, poc005, sec002):
        fn()

    total = len(RESULTS)
    passed = sum(1 for r in RESULTS if r["status"] == "PASS")
    print(f"\n{passed}/{total} cases passed")
    if args.json:
        with open(args.json, "w", encoding="utf-8") as fh:
            json.dump({"total": total, "passed": passed, "results": RESULTS}, fh, indent=2)
        print(f"wrote {args.json}")
    return 0 if passed == total else 1


if __name__ == "__main__":
    raise SystemExit(main())
