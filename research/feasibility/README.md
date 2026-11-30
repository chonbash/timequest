# Phase 0 — Technical Feasibility Study

**Project:** TimeQuest / Family Control Platform (FCP)
**Phase:** 0 (pre-BMAD)
**Status:** CLOSED — CONDITIONAL GO (решение владельца, 2026-11-30)
**Started:** 2026-11-30
**Decision owner:** project owner (`chonbash`)
**Research lead:** Principal Solution Architect / independent technical researcher

## Purpose

Determine, with evidence, whether the FCP product concept is technically realisable on the declared
family device fleet, which mechanisms are available, which components must be built, which
constraints are irreducible, and whether buying or integrating existing products is more rational
than building a custom platform.

This phase does **not** produce a PRD, an approved architecture, production code, a backlog, epics,
or final ADRs. It produces evidence, hypotheses, PoC results, constraints, and a decision package for
BMAD.

## Documents

| # | Document | Status | Purpose |
|---|---|---|---|
| — | [README.md](README.md) | IN PROGRESS | Index, method, gate status |
| — | [HANDOVER.md](HANDOVER.md) | CURRENT | Состояние передачи работы независимому агенту |
| 00 | [00-research-plan.md](00-research-plan.md) | DRAFT | Scope, workstreams, evidence rules, decision rules |
| 01 | [01-project-context.md](01-project-context.md) | DRAFT | Known facts, assumptions, unknowns, boundaries |
| 02 | [02-open-questions.md](02-open-questions.md) | DRAFT | OQ register, impact, blocking status |
| 03 | [03-requirements-catalog.md](03-requirements-catalog.md) | DRAFT | REQ catalogue and CAP mapping |
| 04 | [04-market-research.md](04-market-research.md) | DRAFT | Market landscape; no product offers a cross-device earned-time wallet |
| 05 | [05-ios-feasibility.md](05-ios-feasibility.md) | DRAFT | iOS enforcement mechanics (device-authoritative, no remote write) |
| 05b | [05b-ios-distribution.md](05b-ios-distribution.md) | DRAFT | iOS entitlement, accounts and distribution |
| 06 | [06-windows-feasibility.md](06-windows-feasibility.md) | DRAFT | Windows enforcement mechanisms and edition matrix |
| 06b | [06b-windows-familysafety.md](06b-windows-familysafety.md) | DRAFT | Family Safety: no public API, being deprecated from Windows |
| 07 | [07-macos-feasibility.md](07-macos-feasibility.md) | DRAFT | macOS: Screen Time yes, Family Controls only via Catalyst |
| 08 | [08-smart-tv-feasibility.md](08-smart-tv-feasibility.md) | DRAFT | TV is manual-only; no per-child API on any platform |
| 09 | [09-console-feasibility.md](09-console-feasibility.md) | DRAFT | Console feasibility |
| 10 | [10-network-feasibility.md](10-network-feasibility.md) | DRAFT | Сеть — только вторичный слой; DNS не различает контент |
| 11 | 11-time-management-feasibility.md | **NOT WRITTEN** | Модель проверена кодом (TIME-POC-001…005), отчёт не оформлен |
| 12 | [12-ai-education-feasibility.md](12-ai-education-feasibility.md) | DRAFT | Детерминированная проверка + границы LLM |
| 13 | [13-security-feasibility.md](13-security-feasibility.md) | DRAFT | 22 сценария угроз, приватность, safety |
| 14 | [14-deployment-feasibility.md](14-deployment-feasibility.md) | DRAFT | Три варианта развёртывания, стоимость |
| 15 | [15-capability-matrix.md](15-capability-matrix.md) | DRAFT | Матрица CAP × платформы + правки по FND |
| 16 | [16-build-buy-integrate.md](16-build-buy-integrate.md) | DRAFT | Варианты A–E, рекомендация E→C |
| 17 | [17-hypothesis-register.md](17-hypothesis-register.md) | DRAFT | HYP register with P0/P1/P2 |
| 18 | [18-poc-register.md](18-poc-register.md) | DRAFT | PoC register, statuses, blockers |
| 19 | [19-risk-register.md](19-risk-register.md) | DRAFT | Сводный реестр рисков RSK-001…032 |
| 20 | [20-evidence-register.md](20-evidence-register.md) | DRAFT | Индекс EVD + лично перепроверенные источники |
| 21 | [21-independent-review.md](21-independent-review.md) | COMPLETE | Независимое ревью: оценка прогона 1, дефекты, ограничения, блокеры |
| 22 | [22-feasibility-decision.md](22-feasibility-decision.md) | **APPROVED (CONDITIONAL GO)** | Решение, принятые пробелы, риски, кандидаты в Technical Enablers |
| 23 | [23-bmad-handover.md](23-bmad-handover.md) | READY | Пакет передачи в BMAD Analysis / Product Discovery |
| 24 | [24-native-api-matrix.md](24-native-api-matrix.md) | DRAFT | OP-01…14 × платформы: конкретные API, payload'ы, статусы |
| 25 | [25-oss-reuse-matrix.md](25-oss-reuse-matrix.md) | DRAFT | Переиспользование: NanoMDM и др., лицензии и рекомендации |
| 26 | [26-device-management-proposal.md](26-device-management-proposal.md) | DRAFT | Интеграция по платформам + сквозные PoC Block→Grant→Expire |

Supporting material:

- [`_research-brief.md`](_research-brief.md) — shared conventions for research subagents.
- [`evidence/`](evidence/) — source notes and captured excerpts.
- [`poc-results/`](poc-results/) — raw PoC outputs, logs, screenshots, measurements.
- [`review/`](review/) — independent review working papers.
- [`../../poc/`](../../poc/) — isolated PoC code, one directory per workstream.
- [`../../poc/RUNBOOK.md`](../../poc/RUNBOOK.md) — единый порядок запуска платформенных PoC владельцем.

## Status vocabulary

| Status | Meaning in this study |
|---|---|
| VERIFIED | Reproduced by an experiment on the target platform, with artefacts |
| DOCUMENTED | Supported by official vendor/API documentation, not reproduced here |
| CONDITIONAL | Realisable only if stated additional conditions hold |
| PARTIAL | Only part of the requirement can be met |
| UNOFFICIAL | Requires an unsupported/unofficial mechanism |
| UNSUPPORTED | Evidence of no support or incompatibility |
| UNKNOWN | Insufficient evidence; must not be treated as available |

Confidence: **High** (primary source + reproducible detail), **Medium** (primary source but
environment-dependent), **Low** (secondary/indirect evidence or material ambiguity).

`DOCUMENTED` is never promoted to `VERIFIED` in this study without a PoC on the real target.

## Фактическое окружение на конец сессии (2026-11-30)

| Ресурс | Состояние |
|---|---|
| macOS | 26.5.1 arm64, Xcode 26.6, iOS SDK 26.5 |
| iOS-платформа | установлена в ходе работы (`xcodebuild -downloadPlatform iOS`), симулятор iOS 26.5 (iPhone 17) работает |
| iOS-устройство | не подключено; Apple Developer/entitlement отсутствуют |
| PowerShell | portable 7.4.6 в `~/.hermes/cache/scratch/pwsh` (для проверки синтаксиса и стабов) |
| VMware Fusion | 26.0.1, `vmrun` 1.17.0 |
| Windows VM | Windows 11 Pro ARM64 build 26200.9974, 2 vCPU/4 GB, NAT, ВМ **зашифрована** (vmrun требует пароль) |
| Docker | 29.9.3 (не использовался) |

Подробности передачи — в [HANDOVER.md](HANDOVER.md).

## Gate status

| Gate | Status | Evidence |
|---|---|---|
| Gate 0 — Research readiness | **PASSED** | Контекст, OQ, REQ, HYP, план PoC, правила доказательности, разведка среды |
| Gate 1 — Market & documentation | **PASSED с одним пробелом — принят владельцем** | 04–10, 12–20, 24–26 готовы; не оформлен 11 (модель времени) — проверен кодом |
| Gate 2 — Experimental validation | **PARTIAL — принят владельцем** | TIME/EDU/SEC — PASSED (логика); iOS — сборка + симулятор, устройство не запускалось; Windows — прогон 1 (9 PASS/3 FAIL/1 INFO, вердикты частично недействительны), прогон 2 не выполнен; iOS-устройство/TV/консоли — не запускались |
| Gate 3 — Independent review | **COMPLETE — замечания открыты и приняты владельцем** | `21-independent-review.md`: 10 существенных дефектов, из них исправлено 8 в коде; прогон 2 не выполнен |
| Gate 4 — Feasibility decision | **CONDITIONAL GO** | `22-feasibility-decision.md`, решение владельца 2026-11-30 |

## Закрытие Phase 0

Phase 0 закрыта **решением владельца** со статусом **CONDITIONAL GO**. Цель фазы признана достигнутой:
системные механизмы, готовые продукты и технические подходы, достаточные для начала продуктового
проектирования, установлены; фундаментальных блокеров для MVP не найдено.

**Критерии, выполненные не полностью, приняты владельцем для перехода к продуктовому проектированию.
Они НЕ подтверждены экспериментально и НЕ переклассифицированы:** ни один платформенный PoC не получил
статус PASSED; вердикты прогона 1, признанные недействительными, остаются такими; незавершённые
эксперименты перенесены в кандидаты Technical Enablers (`22` §6).

Перечень принятых пробелов — `22-feasibility-decision.md` §3; риски — §5; условия — §4.
Пакет передачи — `23-bmad-handover.md`. Дальнейшее расширение feasibility study не выполняется.

## Environment limitations recorded at start

Recon run on 2026-11-30 on the research workstation:

- macOS 26.5.1 (arm64), Xcode 26.6, Swift 6.3.3, Node 26.11.1, pnpm 12.4.2, Python 3.9.6,
  uv 0.12.17, Docker 29.9.3 with Compose v5.7.1.
- **0 valid code-signing identities.**
- **No connected iOS devices.** No simulator runtime was installed at session start (iOS 26.5 platform was installed later, see below).
- No Windows, Smart TV, or gaming-console hardware is attached to this environment.
- Outbound HTTPS access to Apple, Microsoft, and GitHub documentation works.

Consequence: iOS, Windows, TV, console, and cross-device PoCs cannot be marked VERIFIED here. They
must be `BLOCKED` until the owner provides hardware, accounts, and explicit permission. Local
logic-only PoCs (wallet invariants, idempotency, lease expiry simulation) can still be executed and
are clearly labelled as non-platform evidence.

## Decision rule

The final decision must not be `GO` while any P0 hypothesis that could invalidate the core product
scenario remains unverified. Permitted outcomes are defined in the master brief: GO, CONDITIONAL GO,
PIVOT, BUY, NO-GO, DEFERRED. The decision document will state which requirements are proven,
conditional, partial, unsupported, or unknown, and which owner decisions are required.

**Реализовано 2026-11-30:** владелец выбрал **CONDITIONAL GO**. Непроверенные P0-условия не признаны
подтверждёнными; они перенесены в `22` §3 (принятые пробелы), §4 (условия) и §5 (риски), а
незавершённые эксперименты — в §6 (кандидаты Technical Enablers).

## Traceability chain

`REQ → CAP → HYP → EVD → POC → RESULT → RSK → DEC`

Identifiers are unique within this study:

- `REQ-###` requirements
- `CAP-###` capabilities
- `HYP-###` hypotheses
- `EVD-###` evidence
- `POC-###` (platform-prefixed, e.g. `IOS-POC-001`) experiments
- `RSK-###` risks
- `FND-###` review findings
- `DEC-###` study decisions
- `OQ-###` open questions
- `ASM-###` explicit assumptions

## Non-goals

- No production code, production credentials, or deployment.
- No final architecture or technology-stack selection.
- No claim that a simulator, mock, or emulator proves a platform capability.
- No covert monitoring, keylogging, screen recording, or interception of personal communications.
- No bypass of parental consent, platform terms, or account protections.
