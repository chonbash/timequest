# 16 — Build vs Buy vs Integrate

**Status:** DRAFT (Gate 4 input)
**Date:** 2026-11-30
**Rule:** mandatory constraints are evaluated **before** scores. An option that violates a hard
constraint is excluded regardless of its total.

## 1. Options

| ID | Option | Definition | What it actually enforces with |
|---|---|---|---|
| A | **Buy** | Ready-made parental control only; no custom code | Qustodio / Apple Screen Time / Microsoft Family Safety / Bark class products |
| B | **Buy + Education Layer** | A bought product enforces; we add education, rewards and a parent view | Vendor product for enforcement, our app for tasks/receipts |
| C | **Hybrid Platform** | Our control plane (wallet, policy intent, education) integrating with platform-native mechanisms | Apple Screen Time API, Windows agent + policy, native TV/console controls, DNS |
| D | **Custom Platform** | Build enforcement agents ourselves on every platform | Custom agents everywhere, including iOS |
| E | **Reduced Scope** | C restricted to the platforms where automation is proven, manual elsewhere | iOS + Windows automated; macOS/TV/console manual with parent confirmation |

## 2. Hard constraints (pass/fail)

| ID | Constraint | A | B | C | D | E |
|---|---|---|---|---|---|---|
| HC-1 | No covert surveillance / keylogging / screen recording | PASS (products vary; must audit) | PASS | PASS | PASS (by design) | PASS |
| HC-2 | No unofficial API as the sole path for a P0 requirement | PASS | PASS | PASS | FAIL (iOS has no remote write; would need private APIs) | PASS |
| HC-3 | No indefinite unlock on outage | UNKNOWN (vendor behaviour) | UNKNOWN | PASS (bounded leases, TIME-POC-005) | PASS | PASS |
| HC-4 | No negative balance or double payment | N/A (no wallet) | FAIL (no shared ledger; double-credit risk unmanaged) | PASS (18/18) | PASS | PASS |
| HC-5 | Emergency communication and education stay available | PASS | PASS | PASS | PASS | PASS |
| HC-6 | Lawful, sustainable installation | PASS | PASS | CONDITIONAL (entitlement + supervised devices; supports Apple Configurator, no ABM needed for iOS) | FAIL (requires private APIs) | CONDITIONAL |
| HC-7 | Child-data minimisation satisfiable | PARTIAL (vendor cloud) | PARTIAL | PASS | PASS | PASS |
| HC-8 | No root/jailbreak/disabled platform security | PASS | PASS | PASS | FAIL | PASS |

**Excluded by hard constraints:** **D** (needs private APIs or MDM on iOS; would break HC-2/HC-6/HC-8).
**B** fails HC-4 as designed — a vendor product cannot own our ledger, so double-credit cannot be
prevented — but survives if scoped so that the vendor only *enforces* and never accounts. With that
rescoping B collapses into C/E, which is itself a finding: "Buy + education layer" is not a distinct
architecture, it is a reduced hybrid.

## 3. Scored comparison (weights from 00-research-plan §9)

Scores 1–5, higher is better. Scores are judgements anchored on this study's evidence; they are not
measurements.

| Criterion | Weight | A Buy | B Buy+Edu | C Hybrid | E Reduced |
|---|---:|---:|---:|---:|---:|
| Coverage of P0 requirements | 25% | 2 | 3 | 4 | 4 |
| Automation / manual burden | 15% | 2 | 2 | 3 | 4 |
| Robustness / bypass resistance | 15% | 3 | 3 | 3 | 3 |
| Privacy / safety / legal | 15% | 2 | 3 | 4 | 4 |
| Development effort (inverse) | 10% | 5 | 4 | 2 | 3 |
| Operating cost / TCO | 8% | 2 | 2 | 4 | 4 |
| Maintainability / vendor-change risk | 7% | 2 | 2 | 3 | 4 |
| UX quality | 5% | 4 | 4 | 4 | 4 |
| **Weighted total** | 100% | **2.5** | **2.9** | **3.5** | **3.8** |

Sensitivity: E beats C on effort and maintainability; C beats E on coverage only if macOS/TV automation
is proven, which it is not. If MAC-POC-001 succeeds and the TV were replaced with a Google TV, C would
pass E. The ordering is therefore stable only for the **current** fleet.

## 4. Coverage detail (why A scores 2 on P0)

| Concept step | A | B | C | E |
|---|---|---|---|---|
| Base daily allowance | vendor per-device only | vendor per-device | yes | yes |
| Single balance across devices | no | no | yes (bounded) | yes (bounded) |
| Consume by real use | per-device | per-device | yes where measurable | yes on iOS/Win |
| Block at exhaustion | per-device | per-device | yes | yes |
| Education block + verification | no | yes | yes | yes |
| Credit earned time | no | partial | yes | yes |
| Child activates on a device | no | partial | yes | yes |
| Auto re-lock | per-device | per-device | yes (lease) | yes (lease) |
| TV/console per child | per vendor | per vendor | manual/semi | manual |
| Cross-device anti-double-spend | no | no | yes | yes |

A meets roughly 2.5 of 7 core steps; that is the quantitative basis for "buy alone is insufficient".

## 5. Effort ranges (assumptions stated)

Assumptions: one experienced developer, part-time evenings, no prior codebase, iOS entitlement granted
on the first attempt, no TV/console automation, content authored in-house.

| Option | Range (person-weeks) | Dominant cost driver |
|---|---:|---|
| A | 0.5–1 | configuration, not engineering |
| B | 4–8 | education subsystem + glue + two data models that do not reconcile |
| C | 10–16 | iOS app + extensions, Windows agent, policy service, ledger, operations |
| E | 6–10 | iOS app + Windows agent + ledger + education |
| D | 20–35+ | four agents, two of which cannot exist in supported form |

Ranges assume the entitlement is granted. If Apple requires a formal review cycle, add calendar time,
not engineering time. These are **research-grade estimates**, not a plan.

## 6. Recommendation

**Recommended: E now, with C as the growth path.**

- E keeps the product's core value (single balance + earned time + auto re-lock) on the two platforms
  where a supported mechanism exists (iOS child account; Windows with a custom agent), and treats
  macOS/TV/console as **manual or native-only** with explicit session records.
- A is rejected: it cannot deliver the concept (2.5/7 steps) and no vendor exposes an API a wallet can
  trust.
- B is rejected as a separate option: without owning the ledger it fails HC-4; and once it owns the
  ledger it *is* C/E.
- C is deferred, not rejected: each increment (macOS via Catalyst, TV via Google TV) is added only
  after its PoC passes.
- D is excluded by hard constraints.

**What the owner buys with E:** a working earn-to-play loop on the two main devices, honest manual
handling of TV/console, and no dependency on unofficial APIs.

**What the owner gives up:** automatic per-child TV/console accounting, and macOS automation until
MAC-POC-001 is run.

## 7. Обновление после анализа системных API (2026-11-30)

Проверка MDM/DDM не отменяет выбор варианта, но меняет его состав:

1. **Удалённая блокировка iOS теперь не требует собственного механизма.** Supervised + MDM
   (`blockedAppBundleIDs`) закрывает OP-03/04/08/10/13 системными средствами. Собственная разработка
   сокращается до таймера (Screen Time API) и UI.
2. **Но появляется цена настройки:** Prepare стирает телефон, нужен Mac, кабель и APNs-сертификат. Это
   разовая операция на устройство и необратимое решение для владельца (`OQ-003`, `OQ-016`).
3. **Windows переходит из «неясно» в «зависит от редакции»:** AppLocker CSP поддерживает **Pro**
   (не только Enterprise). Если у детей Home — автоматический контроль `UNSUPPORTED`.
4. **macOS остаётся P1:** `DeniedBinaries` есть с 27.0, но супервизия Mac требует ABM, чего у семьи нет.
5. **Вариант E сохраняется**, но формулировка меняется: «iOS — системный MDM + Screen Time; Windows —
   AppLocker + служба; macOS/TV/консоли — вручную». Оценки трудозатрат не уменьшаются: экономия на
   серверной части компенсируется настройкой и эксплуатацией сертификатов.

Скорректированная оценка покрытия P0 для E: **4/5** (было 4/5 — без изменений), робастность: **4/5**
(было 3/5) за счёт неудаляемого профиля на iOS.
