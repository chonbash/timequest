"""TIME-POC reference model: central time wallet + bounded device leases.

LOGIC-ONLY. This module tests accounting invariants, not any platform capability.
It is deliberately dependency-free (stdlib only) and models the server-side
authority separately from the device-side enforcer, because the interesting
failures happen at the boundary between the two.

Identifiers used here map to research/feasibility/18-poc-register.md:
  TIME-POC-001  no negative balance / no double spend under concurrency
  TIME-POC-002  reservation -> commit -> release invariants
  TIME-POC-003  clock tamper and offline lease bounds
  TIME-POC-004  revocation and concurrency semantics
  TIME-POC-005  server outage never yields unbounded unlock
"""

from __future__ import annotations

import hashlib
import hmac
import threading
import time
import uuid
from dataclasses import dataclass, field
from typing import Dict, List, Optional, Tuple


# --------------------------------------------------------------------------
# Errors
# --------------------------------------------------------------------------

class InvariantViolation(Exception):
    """Raised when a would-be illegal state transition is attempted."""


class ReplayRejected(InvariantViolation):
    pass


class LeaseRejected(InvariantViolation):
    pass


# --------------------------------------------------------------------------
# Time wallet
# --------------------------------------------------------------------------

@dataclass(frozen=True)
class Entry:
    entry_id: str
    child_id: str
    seconds: int          # positive = credit, negative = debit
    kind: str             # allowance | education_credit | grant | reserve | refund | usage
    idem_key: str         # idempotency key; unique per logical operation
    day: str              # local day bucket for the daily cap
    at: float             # server time


class Wallet:
    """Append-only ledger with idempotent operations.

    The balance is never stored as a mutable counter: it is derived from the
    ledger, so a crash between "check" and "write" cannot create time.
    """

    def __init__(self, daily_cap_seconds: int = 4 * 3600) -> None:
        self._lock = threading.RLock()
        self._entries: List[Entry] = []
        self._idem: Dict[str, Entry] = {}
        self._daily_cap = daily_cap_seconds
        self._allowance_granted: Dict[Tuple[str, str], int] = {}

    # -- internals ---------------------------------------------------------
    def _append(self, child_id: str, seconds: int, kind: str, idem_key: str, day: str, at: float) -> Entry:
        existing = self._idem.get(idem_key)
        if existing is not None:
            # Idempotency: the same logical operation never posts twice.
            if (existing.child_id, existing.seconds, existing.kind) != (child_id, seconds, kind):
                raise ReplayRejected(f"idempotency key reused with different payload: {idem_key}")
            return existing
        e = Entry(uuid.uuid4().hex, child_id, seconds, kind, idem_key, day, at)
        self._entries.append(e)
        self._idem[idem_key] = e
        return e

    # -- queries -----------------------------------------------------------
    def balance(self, child_id: str) -> int:
        with self._lock:
            return sum(e.seconds for e in self._entries if e.child_id == child_id)

    def consumed_on(self, child_id: str, day: str) -> int:
        """Entertainment seconds actually consumed on a given local day."""
        with self._lock:
            return -sum(
                e.seconds for e in self._entries
                if e.child_id == child_id and e.day == day and e.kind == "usage"
            )

    def outstanding(self, child_id: str) -> int:
        """Seconds currently held by reservations (neither used nor refunded)."""
        with self._lock:
            held = sum(
                e.seconds for e in self._entries
                if e.child_id == child_id and e.kind in ("reserve", "refund", "forfeit")
            )
            return max(0, -held)

    def entries(self, child_id: Optional[str] = None) -> List[Entry]:
        with self._lock:
            return [e for e in self._entries if child_id is None or e.child_id == child_id]

    # -- operations --------------------------------------------------------
    def grant_daily_allowance(self, child_id: str, day: str, seconds: int, at: float) -> Entry:
        with self._lock:
            key = (child_id, day)
            if key in self._allowance_granted:
                return self._idem[f"allowance:{child_id}:{day}"]
            if seconds <= 0:
                raise InvariantViolation("allowance must be positive")
            self._allowance_granted[key] = seconds
            return self._append(child_id, seconds, "allowance", f"allowance:{child_id}:{day}", day, at)

    def credit_education(self, child_id: str, completion_id: str, seconds: int, day: str, at: float) -> Entry:
        """Credit earned time exactly once per verified completion."""
        if seconds <= 0:
            raise InvariantViolation("credit must be positive")
        with self._lock:
            return self._append(child_id, seconds, "education_credit", f"edu:{completion_id}", day, at)

    def reserve(self, child_id: str, reservation_id: str, seconds: int, day: str, at: float) -> Entry:
        """Move seconds from available balance into a held reservation."""
        if seconds <= 0:
            raise InvariantViolation("reservation must be positive")
        with self._lock:
            if self._daily_cap and (self.consumed_on(child_id, day) + self.outstanding(child_id) + seconds) > self._daily_cap:
                raise InvariantViolation("daily cap would be exceeded")
            if self.balance(child_id) < seconds:
                raise InvariantViolation("insufficient balance")
            return self._append(child_id, -seconds, "reserve", f"reserve:{reservation_id}", day, at)

    def commit_usage(self, child_id: str, reservation_id: str, lease_id: str, used: int, total: int, day: str, at: float) -> List[Entry]:
        """Convert a reservation into actual usage and refund the unused part."""
        if used < 0 or total <= 0 or used > total:
            raise InvariantViolation("invalid usage accounting")
        with self._lock:
            # The whole reservation is released; real usage is posted separately.
            # (Posting only `total - used` as the refund would double-debit.)
            out = [self._append_child_usage(child_id, lease_id, -used, day, at)]
            refund = total
            if refund > 0:
                out.append(self._append(child_id, refund, "refund", f"refund:{lease_id}", day, at))
            return out

    def _append_child_usage(self, child_id: str, lease_id: str, delta: int, day: str, at: float) -> Entry:
        # usage is a distinct kind so it counts toward the daily cap
        existing = self._idem.get(f"usage:{lease_id}")
        if existing is not None:
            return existing
        e = Entry(uuid.uuid4().hex, child_id, delta, "usage", f"usage:{lease_id}", day, at)
        self._entries.append(e)
        self._idem[f"usage:{lease_id}"] = e
        return e

    def forfeit(self, child_id: str, reservation_id: str, day: str, at: float) -> Entry:
        """Server-side reclaim of an expired reservation: no time is returned."""
        with self._lock:
            return self._append(child_id, 0, "forfeit", f"forfeit:{reservation_id}", day, at)


# --------------------------------------------------------------------------
# Lease authority
# --------------------------------------------------------------------------

@dataclass
class Lease:
    lease_id: str
    child_id: str
    device_id: str
    policy_version: int
    issued_at: float          # server wall clock, UTC epoch seconds
    expires_at: float
    budget: int               # seconds reserved for this lease
    max_offline: int          # hard bound on lease length
    revoked: bool = False

    def covers(self, child_id: str, device_id: str) -> bool:
        return self.child_id == child_id and self.device_id == device_id


class LeaseAuthority:
    """Issues, revokes and settles leases. Owns the reservation lifecycle."""

    def __init__(self, wallet: Wallet, max_offline_seconds: int = 900, max_concurrent: int = 1,
                 max_lease_seconds: int = 6 * 3600) -> None:
        self._lock = threading.RLock()
        self.wallet = wallet
        self.max_offline = max_offline_seconds   # required server check-in window
        self.max_lease = max_lease_seconds       # absolute session length ceiling
        self.max_concurrent = max_concurrent
        self._leases: Dict[str, Lease] = {}
        self._settled: set = set()

    def issue(self, child_id: str, device_id: str, seconds: int, day: str, now: float, ttl: Optional[int] = None) -> Lease:
        with self._lock:
            active = [l for l in self._leases.values()
                      if l.child_id == child_id and not l.revoked and l.expires_at > now]
            if len(active) >= self.max_concurrent:
                raise LeaseRejected("concurrency limit reached")
            ttl = min(ttl if ttl is not None else seconds, self.max_lease)
            if ttl <= 0:
                raise LeaseRejected("ttl must be positive")
            lease_id = uuid.uuid4().hex
            self.wallet.reserve(child_id, lease_id, seconds, day, now)
            lease = Lease(lease_id, child_id, device_id, 1, now, now + ttl, seconds, self.max_offline)
            self._leases[lease_id] = lease
            return lease

    def get(self, lease_id: str) -> Optional[Lease]:
        return self._leases.get(lease_id)

    def validate_for(self, lease_id: str, child_id: str, device_id: str, now: float) -> Lease:
        with self._lock:
            lease = self._leases.get(lease_id)
            if lease is None:
                raise LeaseRejected("unknown lease")
            if not lease.covers(child_id, device_id):
                raise LeaseRejected("lease bound to another child/device")
            if lease.revoked:
                raise LeaseRejected("lease revoked")
            if now >= lease.expires_at:
                raise LeaseRejected("lease expired")
            return lease

    def revoke(self, lease_id: str, now: float) -> None:
        with self._lock:
            lease = self._leases[lease_id]
            lease.revoked = True
            self._settle(lease, used=0, now=now, day=self._day_of(lease, now))

    def settle(self, lease_id: str, used: int, now: float, day: str) -> None:
        """Report actual usage; safe to call repeatedly."""
        with self._lock:
            lease = self._leases[lease_id]
            if lease_id in self._settled:
                return
            self._settle(lease, used=min(used, lease.budget), now=now, day=day)

    def _settle(self, lease: Lease, used: int, now: float, day: str) -> None:
        if lease.lease_id in self._settled:
            return
        self._settled.add(lease.lease_id)
        self.wallet.commit_usage(lease.child_id, lease.lease_id, lease.lease_id, used, lease.budget, day, now)

    @staticmethod
    def _day_of(lease: Lease, now: float) -> str:
        return time.strftime("%Y-%m-%d", time.gmtime(now))


# --------------------------------------------------------------------------
# Device-side enforcer (the only thing that still works offline)
# --------------------------------------------------------------------------

ALLOW = "ALLOW"
DENY = "DENY"


@dataclass
class DevicePolicy:
    """What the device persists across power loss.

    Note what is NOT here: any student-supplied or device-supplied expiry
    extension. The device can only shorten the server-issued window.
    """
    lease: Optional[Lease] = None
    boot_id: str = field(default_factory=lambda: uuid.uuid4().hex)
    monotonic_at_grant: float = 0.0
    max_seen_wall: float = 0.0
    clock_skew_tolerance: float = 120.0


class DeviceEnforcer:
    def __init__(self, policy: Optional[DevicePolicy] = None) -> None:
        self.p = policy or DevicePolicy()

    def install(self, lease: Lease, now_wall: float, monotonic: float) -> None:
        self.p.lease = lease
        self.p.monotonic_at_grant = monotonic
        self.p.max_seen_wall = max(self.p.max_seen_wall, now_wall)

    def evaluate(self, now_wall: float, monotonic: float) -> Tuple[str, str]:
        lease = self.p.lease
        if lease is None:
            return DENY, "no-lease"
        if lease.revoked:
            # Revocation is only visible if it reached the device; offline it is not.
            return DENY, "revoked"
        if now_wall < self.p.max_seen_wall - self.p.clock_skew_tolerance:
            return DENY, "clock-rollback"
        self.p.max_seen_wall = max(self.p.max_seen_wall, now_wall)
        if now_wall >= lease.expires_at:
            return DENY, "expired-wall"
        if now_wall < lease.issued_at - self.p.clock_skew_tolerance:
            return DENY, "before-issue"
        elapsed = monotonic - self.p.monotonic_at_grant
        if elapsed >= lease.budget:
            return DENY, "budget-exhausted"
        if elapsed >= lease.max_offline:
            return DENY, "offline-bound"
        return ALLOW, "ok"


# --------------------------------------------------------------------------
# Reward receipts (education -> ledger separation)
# --------------------------------------------------------------------------

class RewardVerifier:
    """The education service signs a result; the wallet only accepts valid receipts.

    The child's client never holds this key, so it cannot mint a receipt.
    """

    def __init__(self, secret: bytes) -> None:
        self._secret = secret
        self._consumed: set = set()
        self._lock = threading.Lock()

    def sign(self, completion_id: str, child_id: str, seconds: int, nonce: str) -> str:
        msg = f"{completion_id}|{child_id}|{seconds}|{nonce}".encode()
        return hmac.new(self._secret, msg, hashlib.sha256).hexdigest()

    def redeem(self, completion_id: str, child_id: str, seconds: int, nonce: str, sig: str) -> bool:
        msg = f"{completion_id}|{child_id}|{seconds}|{nonce}".encode()
        expected = hmac.new(self._secret, msg, hashlib.sha256).hexdigest()
        if not hmac.compare_digest(expected, sig):
            return False
        with self._lock:
            if completion_id in self._consumed:
                return False
            self._consumed.add(completion_id)
            return True
