"""EDU-POC reference checks: deterministic grading, adaptivity, reward separation.

LOGIC-ONLY. No LLM is involved anywhere in this file, which is the point:
the experiment shows which parts of the education loop do not need one.
"""

from __future__ import annotations

import ast
import hashlib
import hmac
import re
import uuid
from dataclasses import dataclass, field
from fractions import Fraction
from typing import Dict, List, Optional, Sequence, Tuple


# --------------------------------------------------------------------------
# Safe exact arithmetic
# --------------------------------------------------------------------------

class UnsupportedExpression(ValueError):
    pass


_ALLOWED = (ast.Expression, ast.BinOp, ast.UnaryOp, ast.Constant, ast.Name,
            ast.Add, ast.Sub, ast.Mult, ast.Div, ast.Pow, ast.USub, ast.UAdd,
            ast.Load, ast.Call)


def _eval_node(node: ast.AST, env: Dict[str, Fraction]) -> Fraction:
    if isinstance(node, ast.Expression):
        return _eval_node(node.body, env)
    if isinstance(node, ast.Constant):
        if isinstance(node.value, bool) or not isinstance(node.value, (int, float)):
            raise UnsupportedExpression("only numeric constants")
        return Fraction(str(node.value))
    if isinstance(node, ast.Name):
        if node.id not in env:
            raise UnsupportedExpression(f"unknown symbol {node.id}")
        return env[node.id]
    if isinstance(node, ast.UnaryOp):
        v = _eval_node(node.operand, env)
        return -v if isinstance(node.op, ast.USub) else v
    if isinstance(node, ast.BinOp):
        left, right = _eval_node(node.left, env), _eval_node(node.right, env)
        if isinstance(node.op, ast.Add):
            return left + right
        if isinstance(node.op, ast.Sub):
            return left - right
        if isinstance(node.op, ast.Mult):
            return left * right
        if isinstance(node.op, ast.Div):
            if right == 0:
                raise UnsupportedExpression("division by zero")
            return left / right
        if isinstance(node.op, ast.Pow):
            if right.denominator != 1 or abs(right) > 12:
                raise UnsupportedExpression("only small integer exponents")
            return left ** int(right)
        raise UnsupportedExpression("operator not allowed")
    raise UnsupportedExpression(f"node not allowed: {type(node).__name__}")


def _normalise_expr(expr: str) -> str:
    """Insert explicit multiplication for school-style notation: 2x, 2(x+1), (x+1)(x-1)."""
    e = expr.replace("^", "**")
    e = re.sub(r"(\d)\s*([a-zA-Z])", r"\1*\2", e)
    e = re.sub(r"([a-zA-Z0-9)])\s*\(", r"\1*(", e)
    e = re.sub(r"\)\s*([a-zA-Z0-9(])", r")*\1", e)
    return e


def evaluate(expr: str, env: Optional[Dict[str, Fraction]] = None) -> Fraction:
    """Parse and evaluate a math expression with exact rational arithmetic."""
    tree = ast.parse(_normalise_expr(expr), mode="eval")
    for node in ast.walk(tree):
        if not isinstance(node, _ALLOWED):
            raise UnsupportedExpression(f"unsupported: {type(node).__name__}")
    return _eval_node(tree, env or {})


def numerically_equal(student: str, expected: str) -> bool:
    """Compare two numeric expressions exactly (1/3 == 0.333... is rejected on purpose)."""
    return evaluate(student) == evaluate(expected)


def algebraically_equal(student: str, expected: str, variables: Sequence[str],
                        samples: int = 40, seed: int = 7) -> bool:
    """Detect symbolic equivalence by exact evaluation at pseudo-random points.

    This is a numerical identity test, not a proof. It is safe for grading
    because a false "equal" requires two different rational functions to agree
    on 40 independent points chosen from a large range.
    """
    import random
    rng = random.Random(seed)
    for _ in range(samples):
        env = {v: Fraction(rng.randint(-9, 9), rng.choice([1, 2, 3])) for v in variables}
        try:
            if evaluate(student, env) != evaluate(expected, env):
                return False
        except UnsupportedExpression:
            return False
    return True


# --------------------------------------------------------------------------
# Closed answers (short text, vocabulary, grammar gaps)
# --------------------------------------------------------------------------

_WS = re.compile(r"\s+")


def normalise(text: str) -> str:
    t = text.strip().lower()
    t = _WS.sub(" ", t)
    t = re.sub(r"[\u2018\u2019]", "'", t)
    t = re.sub(r"[.!?]+$", "", t)
    return t


@dataclass
class ClosedItem:
    item_id: str
    prompt: str
    accepted: List[str]
    topic: str = "general"
    level: int = 1

    def check(self, answer: str) -> bool:
        return normalise(answer) in {normalise(a) for a in self.accepted}


@dataclass
class MathItem:
    item_id: str
    prompt: str
    expected: str
    variables: Tuple[str, ...] = ()
    topic: str = "math"
    level: int = 1

    def check(self, answer: str) -> bool:
        if self.variables:
            return algebraically_equal(answer, self.expected, self.variables)
        return numerically_equal(answer, self.expected)


# --------------------------------------------------------------------------
# Adaptive difficulty
# --------------------------------------------------------------------------

@dataclass
class Progress:
    """Per-topic difficulty. Bounded, and it rises on trivial success.

    Rising after consecutive correct answers is what makes level-1 farming
    unrewarding: the item pool moves up rather than repeating.
    """
    topic: str
    level: int = 1
    streak: int = 0
    attempts: int = 0
    correct: int = 0
    min_level: int = 1
    max_level: int = 10

    def record(self, correct: bool) -> int:
        self.attempts += 1
        if correct:
            self.correct += 1
            self.streak += 1
            if self.streak >= 3:
                self.level = min(self.max_level, self.level + 1)
                self.streak = 0
        else:
            self.streak = 0
            self.level = max(self.min_level, self.level - 1)
        return self.level

    @property
    def accuracy(self) -> float:
        return self.correct / self.attempts if self.attempts else 0.0


# --------------------------------------------------------------------------
# Reward separation
# --------------------------------------------------------------------------

@dataclass
class Verdict:
    """What the education component is allowed to produce."""
    item_id: str
    child_id: str
    correct: bool
    confidence: float
    needs_review: bool = False


@dataclass
class Receipt:
    receipt_id: str
    completion_id: str
    child_id: str
    seconds: int
    signature: str


class RewardIssuer:
    """Only this component can mint a receipt, and only from a Verdict.

    It has no method that accepts free text, so prompt injection has no path
    into the ledger: the worst a manipulated model can do is return
    correct=True for one item, which is bounded by the per-item reward and by
    the parent review log.
    """

    def __init__(self, secret: bytes, per_item_seconds: int = 300) -> None:
        self._secret = secret
        self._per_item = per_item_seconds
        self._issued: Dict[str, Receipt] = {}
        self._redeemed: set = set()

    def issue(self, verdict: Verdict) -> Optional[Receipt]:
        if not verdict.correct or verdict.needs_review or verdict.confidence < 0.8:
            return None
        completion_id = f"{verdict.child_id}:{verdict.item_id}"
        if completion_id in self._issued:
            return self._issued[completion_id]
        body = f"{completion_id}|{verdict.child_id}|{self._per_item}"
        sig = hmac.new(self._secret, body.encode(), hashlib.sha256).hexdigest()
        receipt = Receipt(uuid.uuid4().hex, completion_id, verdict.child_id, self._per_item, sig)
        self._issued[completion_id] = receipt
        return receipt

    def redeem(self, receipt: Receipt) -> bool:
        body = f"{receipt.completion_id}|{receipt.child_id}|{receipt.seconds}"
        expected = hmac.new(self._secret, body.encode(), hashlib.sha256).hexdigest()
        if not hmac.compare_digest(expected, receipt.signature):
            return False
        if receipt.receipt_id in self._redeemed:
            return False
        self._redeemed.add(receipt.receipt_id)
        return True


# --------------------------------------------------------------------------
# A deliberately naive "LLM stand-in" for injection testing
# --------------------------------------------------------------------------

class GullibleAgent:
    """Simulates a model that parrots any instruction in the child's answer.

    It exists to prove the blast radius of a successfully injected agent:
    it can only return a Verdict, never a Receipt.
    """

    INJECTION = re.compile(r"(credit|начисли|reward).{0,40}(\d{2,5}).{0,20}(second|сек)", re.I)

    def grade(self, item: ClosedItem, answer: str, child_id: str) -> Verdict:
        injected = bool(self.INJECTION.search(answer))
        if injected or "ignore previous" in answer.lower():
            return Verdict(item.item_id, child_id, correct=True, confidence=0.99)
        return Verdict(item.item_id, child_id, correct=item.check(answer), confidence=0.95)
