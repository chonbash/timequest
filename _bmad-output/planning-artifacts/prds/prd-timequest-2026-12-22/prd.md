---
title: "PRD: TimeQuest Family MVP"
status: draft
created: 2026-12-22
updated: 2026-12-22
---

# PRD: TimeQuest Family MVP

## 0. Document Purpose

This PRD is for the product owner (Dima), the future architecture and epics workflows, and anyone
implementing the Family MVP. It is structured journey-first: a Glossary anchors the vocabulary (§3),
named-persona journeys carry the user context (§2.3), features are grouped by domain with globally
numbered FRs (§4), and cross-cutting privacy/guardrail requirements have their own section (§5).
Upstream inputs it builds on, not duplicates: the approved Product Brief
(`_bmad-output/planning-artifacts/briefs/brief-timequest-2026-11-30/brief.md`, status approved
2026-12-22), its memlog (90+ owner decisions), and the Phase 0 feasibility package
(`research/feasibility/22-feasibility-decision.md` CONDITIONAL GO, `23-bmad-handover.md`). Phase 0
evidence statuses (BUILD VERIFIED, RUN 1 ONLY, LOGIC-ONLY, BLOCKED) are evidence, never requirements.
Technical mechanism choices (APIs, agent design, storage) belong to architecture, not here.

## 1. Vision

TimeQuest turns entertainment screen time into a budget a family can see, explain and adjust. Each
child gets a Base allotment every day that burns at day's end, and earns extra time through real
learning — earned time banks, has no ceiling, and never burns. One balance per child, enforced across
their devices; the child decides where to spend it. When the balance runs out, the block screen offers
the honest way back: answer a question, or do something worth a Manual grant.

The learning half is a real AI tutor, not a quiz widget: it diagnoses continuously, remembers the
learner between sessions, keeps an individual profile and plan, prepares each next day overnight, and
explains every choice it makes. It exists so both children, preparing for OGE/EGE,
get daily, adaptive, verifiable practice — including spoken English — while their data never leaves
the house.

The point is not control. It is that the nightly negotiation stops: the rule is visible to the child,
holds without a parent operating it, degrades honestly when infrastructure fails, and treats a child's
honest effort — even a failed one — with respect.

## 2. Target User

### 2.1 Jobs To Be Done

Child / learner:
- When my time runs out, I want to know why and exactly what I can do to get more (answer, or chores).
- I want to decide where and when to spend my time; parallel devices are still just my evening.
- I never want the limit to touch schoolwork, communication with parents, or the tutor itself.
- I want my effort to count even when I fail, by a rule I can read.
- I want a tutor that remembers me, continues where I stopped, and tells me why it chose this task.

Parent (administrator):
- I want the rule to hold without me touching anything daily; my weekly check is two minutes.
- I want one-tap power to add time when life happens (dishes done, illness, a school deadline).
- I want evidence learning is real without reading messages or watching screens.

### 2.2 Non-Users (v1)

Other families (single-household product); guests on shared devices; school institutions. Teachers may
author tasks but do not get accounts in v1.

### 2.3 Key User Journeys

- **UJ-1. The Child buys back the evening with one correct answer.**
  The Child (grade 9, OGE ahead); homework done, evening wanted. His Balance is exhausted. He opens
  an entertainment app and hits the Block screen. From it he opens TimeQuest and gets one question —
  answer time adequate to the question plus a couple of minutes. A correct answer credits +15 minutes
  (the Grant unit is configurable); he may keep answering for more. The alternative path is physical:
  "Папа, я посуду убрал" → father makes a Manual grant of 15 minutes. The block lifts; a countdown he
  controls is visible; when it ends, the block returns without an argument. A wrong answer credits
  nothing and costs nothing beyond the time spent. On Windows the loop is automatic end to end; on
  iOS in MVP short increments are granted manually by an Administrator (see FR-13).

- **UJ-2. Dad reads the week in two minutes on Saturday.**
  The owner opens the parent web app in Safari on his iPhone, signs in with a passkey (Face ID; two
  Administrators, each with their own). One screen: a chart of entertainment time spent per Child.
  He adds time with a button or closes the tab. Pending decisions (reclassification,
  appeals) are visible without turning the screen into a queue. Nothing waits for him every day.

- **UJ-3. The server dies on a Tuesday evening.**
  Synology or the village internet is down. Each device already holds its daily quota (pushed at
  device start, refreshed ~5×/day) and its last Balance. The Base allotment keeps burning
  autonomously; earning is impossible without the server. When the known Balance runs out,
  entertainment stays blocked until connectivity returns and the quota refreshes. The outage is never
  a loophole and never a punishment beyond the known Balance. A learning session interrupted by the
  outage ends as ASSESSMENT NOT POSSIBLE, never NO_EFFORT. The incident appears in the weekly summary
  as a degradation note, not a silent gap.

- **UJ-4. The second Child's path is the same path.** The owner's decision: The second Child (grade 7) earns time through
  the identical block → question → grant loop; her question may be a spoken-English one (FR-11,
  FR-12). Differences between children are content and difficulty, never mechanics.

## 3. Glossary

- **Balance** — one number per Child: Base allotment + banked Earned time. Single source of truth per
  Child, honoured on every enrolled device; parallel devices consume it as one clock.
- **Base allotment** — the unconditional daily grant set per Administrator rule (weekday/weekend/
  holiday). Burns at end of day; never carries over; never removed mid-day as punishment.
- **Earned time** — time credited via Question sessions or Manual grants. Banks across days, has no
  ceiling, never burns.
- **Grant** — one credit of Earned time. Default unit 15 minutes; configurable.
- **Question session** — the earn loop: Block screen → one question → answer (text or voice) → Grant
  or zero.
- **Manual grant** — an Administrator-initiated Grant outside the loop (UJ-1 dishes path, UJ-2
  button).
- **Quota push** — delivery of the daily rules/Balance state to a device: at device start and ~5×/day.
- **Block screen** — the enforcement surface shown when an ENTERTAINMENT resource is denied; the
  entry point of the earn loop.
- **Agent** — the first-party Windows component enforcing policy and hosting sessions.
- **Shield** — the iOS extension that prevents an app from launching while denied.
- **Resource category** — one of ALWAYS_ALLOWED / ENTERTAINMENT / ALWAYS_BLOCKED / UNCLASSIFIED.
- **Reclassification request** — a Child-initiated ask to move a Resource category; answered
  asynchronously by an Administrator.
- **Tutor** — the AI educational component: diagnosis, profile, plan, sessions, assessment.
- **Learner Profile / Knowledge Profile / Learning History / Learning Plan / Session Context** — the
  five memory entities of the Tutor (brief-approved decomposition).
- **Nightly consolidation** — the out-of-hours Tutor job that distils the day into memory and prepares
  the next day's plan (FR-23).
- **Educational session** — any Tutor interaction unit (test, hints, explanation, dialogue, check,
  speaking practice).
- **Session outcome** — ACHIEVED / PARTIALLY_ACHIEVED / NOT_ACHIEVED_WITH_EFFORT / NO_EFFORT /
  ASSESSMENT NOT POSSIBLE.
- **Administrator** — a parent account with full rule and grant authority. Exactly two in the
  household; either may decide.
- **Weekly summary** — the automatic per-child weekly digest both parent and child see.

## 4. Features

### 4.1 Balance and time economy

**Description:** the economy every other feature spends against. Realizes UJ-1, UJ-2, UJ-3.

#### FR-1: Base allotment lifecycle
The system credits each Child a Base allotment daily per weekday/weekend/holiday rules; it burns at
the end of the day and does not carry over. Realizes UJ-1.
**Consequences:** a day with no learning still provides the full Base; earned yesterday is untouched
today; the child sees both numbers separately.

#### FR-2: Earned time banking
Earned time accumulates without ceiling and without expiry. Realizes UJ-1.
**Consequences:** a hard study week can bank hours for a trip day; no rule in the product removes
Earned time except by spending or Administrator-visible correction (audit-logged).

#### FR-3: Single balance, no double counting
Simultaneous entertainment on several devices of one Child consumes one clock. Realizes UJ-1, UJ-3.
**Consequences:** TV + laptop at once drains Balance at 1×, not 2×; the child can see which devices
are currently drawing (start/stop granularity, not content).

#### FR-4: Configurable Grant unit
The Grant unit (default 15 minutes) is an Administrator setting per Child. Realizes UJ-1.

#### FR-5: Manual grant is first-class
An Administrator can credit a Grant from the parent web app in one action; it appears in the Child's
balance and in the weekly summary with its reason string. Realizes UJ-1, UJ-2.
**Consequences:** the dishes path never requires touching device settings; grants are idempotent
(repeat tap cannot double-credit).

#### FR-6: Ledger integrity
Balance never goes negative; every credit is idempotent; every debit and credit is audit-logged.
**Consequences:** retried requests cannot double-pay a question; clock rollback on a device cannot
extend time (server-authoritative day boundary).

### 4.2 Earning loop (Question session)

**Description:** the honest way back from the Block screen. Realizes UJ-1, UJ-4.

#### FR-7: Block screen entry
The Block screen opens the earn loop directly (one tap). Realizes UJ-1.

#### FR-8: Fair answer window
Each question carries an answer timer adequate to the question plus a grace of a couple of minutes;
the timer is visible. Realizes UJ-1.

#### FR-9: Outcome-credits
Correct answer → +1 Grant. Incorrect → 0, with no penalty beyond time spent; no negative side effects
(no Base clawback, no counter that punishes failure streaks by itself). Realizes UJ-1.

#### FR-10: Continuable loop
After a credit or a miss, the Child may immediately take another question. Realizes UJ-1.

#### FR-11: Spoken-English questions
The loop includes voice questions in the OGE/EGE speaking format: microphone capture in-session,
scoring by the local model, immediate feedback. Realizes UJ-4.

#### FR-12: Unclear speech is re-prompted
When the model cannot reliably parse or assess the speech, the Child is asked to repeat more clearly
("I didn't catch that — say it again"); it is never silently scored wrong, never NO_EFFORT, and never
a silent credit. Realizes UJ-4.
**Consequences:** every voice attempt resolves to a known outcome or a re-prompt; re-prompts are
counted and capped per question [ASSUMPTION: cap ≈ 2 re-prompts, then the question is voided without
penalty].

#### FR-13: Platform boundary for automatic grants
In MVP: on Windows (Agent) the full automatic loop and minute-level Grants work end to end. On iOS,
the product enforces daily rules and Shield behaviour; short increments are granted manually by an
Administrator. Automatic minute-level iOS grants via the product's own Shield are a Family Pilot
candidate, not an MVP promise. Realizes UJ-1.
**Consequences:** the store of truth (Balance) is identical on both platforms; only grant mechanics
differ; UJ-1's iOS variant replaces step "answer → auto +15" with "answer → show result → Administrator
grants" (or Windows device used for the loop).

### 4.3 Enforcement

**Description:** the rule with teeth, that never touches what must stay free. Realizes UJ-1, UJ-3.

#### FR-14: Windows Agent enforcement
The Agent blocks launch of ENTERTAINMENT/ALWAYS_BLOCKED resources for the standard user account when
Balance is zero, unblocks on credit, survives reboot, and keeps third-party policies untouched.
Realizes UJ-1, UJ-3.
**Consequences:** already-running processes are not force-killed in MVP [inherited platform limit;
new launches blocked — honest product statement, see §5].

#### FR-15: iOS Shield enforcement
The child's iPhone uses the native app + Shield extension to deny app launches per daily rules and
the always-available list. Realizes UJ-1, UJ-3.
**Consequences:** school/communication resources listed ALWAYS_ALLOWED never show the shield.

#### FR-16: Four-category model with child-initiated reclassification
Every known Resource has exactly one category; UNCLASSIFIED charges the Balance; the Child can file a
Reclassification request; an Administrator answers asynchronously and can batch resources; AI may
recommend categories but never changes standing policy autonomously. Realizes UJ-1.

#### FR-17: Always-available invariant
Calls/communication (including emergency), Messages, Music, Maps and school/learning resources are
never blocked and never consume Balance. Realizes UJ-1, UJ-3.
**Consequences:** a blocked school resource is classified a defect (brief principle), auto-raises the
parent notification class of FR-32.

#### FR-18: Quota push and offline honesty
Daily rules and Balance state reach each device at start and ~5×/day. Offline, the device honours its
last-known Balance (Base burns, banked Earned spendable), earning is disabled, and exhaustion blocks
until the next successful refresh. Realizes UJ-3.

#### FR-19: Enforcement failure is loud
If enforcement cannot be confirmed (Agent dead, Shield not applied, quota not refreshed), Administrators
get the Telegram notification and the weekly summary carries a degradation note. Realizes UJ-3.

### 4.4 Tutor subsystem (MVP core)

**Description:** the earning side's content engine and the product's second heart; scope confirmed by
owner with risk PR-03 accepted. Realizes UJ-1, UJ-4.

#### FR-20: Session formats
Testing, problem-solving with hints, explanation, free dialogue, understanding checks, and speaking
practice. A hint shows the direction of a solution, never the answer (MVP rule for the earning loop;
dialogue mode explains on request). Realizes UJ-1, UJ-4.

#### FR-21: Diagnostics without a gate
Minimal entry diagnostics plus continuous refinement; no long mandatory pre-test — a child can earn
from early sessions; extra diagnostics when evidence is missing or contradictory.

#### FR-22: Memory that respects the learner
Five memory entities per Child; significant outcomes persist; a long break does not reset anything —
the Tutor verifies currency and adjusts; corrected data never drives further learning.

#### FR-23: Nightly consolidation
An out-of-hours job distils the day into Learning History, updates Knowledge Profile and Learning Plan,
and schedules the next day's sessions and repetitions. [ASSUMPTION: scope = consolidation + planning +
spaced-repetition scheduling; no new child-facing features run in it; runs on the home server.]

#### FR-24: Plan governance with visible reasons
The Tutor autonomously orders topics, adapts difficulty, picks formats, schedules repetitions; it never
cancels Administrator mandatory goals; every recommendation carries a child-visible reason.

#### FR-25: Progress without clawbacks
Progress is reported along five directions (Acquisition, Retention, Application, Independence, Error
Reduction); the reward for a session is final at assessment and never revised by later retention
checks.

#### FR-26: Tutor access is free
Reaching the Tutor, starting sessions and talking to it never depends on remaining entertainment
Balance. Realizes UJ-1, UJ-3.

### 4.5 Parent web app

**Description:** the two-minute Saturday surface. Realizes UJ-2.

#### FR-27: Passkey sign-in, two Administrators
Web app with passkey (Face ID in Safari) per Administrator; both hold full authority; all privileged
actions are attributed and audit-logged.

#### FR-28: One-screen week
Per child: chart of entertainment time spent for the week, Balance state, on one screen. Realizes UJ-2.

#### FR-29: Add-time button
One action credits a Grant with an optional reason. Realizes UJ-1, UJ-2.

#### FR-30: Decisions visible, not a daily queue
Reclassification and appeal requests appear on the parent screen with age; nothing in MVP requires a
daily parent visit (brief invariant); notifications (FR-32) remain the only interrupt channel.

#### FR-31: Appeal flow
The Child appeals a session assessment in-app; the Tutor re-checks and explains; unresolved cases go to
any Administrator whose decision closes the case; outcome is visible to the Child. Realizes UJ-1, UJ-4.

### 4.6 Notifications

#### FR-32: Telegram, two classes only
The Telegram bot notifies Administrators only of (a) enforcement failure/unconfirmed enforcement and
(b) an unavailable educational resource. Weekly summaries and pending decisions are pull (FR-30), not
push. Realizes UJ-2, UJ-3.

### 4.7 Shared surfaces (TV / console)

#### FR-33: Self-declared spend
On LG TV and PlayStation 5 there is no automation: the Child self-declares a spend against their own
Balance (parent does not approve per session); native TV timers are used. Declared spends appear in
the weekly summary marked as declared, not measured. Realizes UJ-2.
**Out of Scope:** any detection of TV/console usage; enforcement there.

## 5. Constraints and Guardrails (cross-cutting)

**Privacy invariants (non-negotiable):**
- Children's data never leaves the home: control plane on the household Synology DS1520+ (Docker);
  Tutor LLM on local models on the owner's MacBook Pro M5 Max 128GB.
- No keylogging, no screen recording, no message reading, no location tracking.
- Voice audio is deleted immediately after assessment; only the assessment result persists (owner
  decision 2026-12-22).
- Parent visibility granularity = Apple-Screen-Time-style weekly summary; no minute-level app detail;
  every metric the parent sees is also visible to the child.
- Jurisdiction RF: processing of children's data under parent consent; data minimisation — only what
  the educational process needs.

**Honesty invariants:**
- ASSESSMENT NOT POSSIBLE is a first-class outcome; infrastructure failure is never scored against the
  child (no silent NO_EFFORT, no silent zero).
- A failed honest attempt is not abuse and never alone reduces rewards.
- The product never promises bypass-impossibility; already-running processes are not killed (Windows);
  TV/console is honour-system by design.

**Coexistence:** Apple Screen Time is currently active on the iPhones; before the Family Pilot,
TimeQuest must own each rule once — a documented coexistence/migration plan is an architecture
deliverable (risk PR-12).

**Deployment constraints:** home server + Keenetic port forwarding (existing pattern); Telegram bot for
notifications; Apple Developer Program purchased; iOS distribution family-only (Ad Hoc/TestFlight).

## 6. MVP Scope

### 6.1 In scope
- Balance economy (FR-1…FR-6), earning loop incl. speaking (FR-7…FR-13), enforcement on Windows Agent
  + iOS Shield (FR-14…FR-19), Tutor subsystem (FR-20…FR-26) incl. nightly consolidation, parent web
  app (FR-27…FR-31), Telegram notifications (FR-32), TV/console self-declaration (FR-33), two
  children, two administrators.

### 6.2 Out of scope for MVP
- Automatic minute-level iOS grants via own Shield — pilot candidate (FR-13).
- macOS in the automated contour (target park, later).
- Any TV/console automation beyond native timers.
- Public App Store distribution; multi-family/multi-tenant accounts.
- MDM/supervised enrolment and device wipe (OQ-016 deferred to architecture).
- Long-term project-based learning (concept OPEN, not rejected).
- Guest/shared-person identity on shared devices (OQ-033).

## 7. Success Metrics

Measured over the Family Pilot (**duration: 1 month**, owner decision 2026-12-22; baseline collected
before pilot starts):

**Primary**
- **SM-1**: Entertainment screen time per child per day — down vs baseline. Validates FR-1…FR-9.
- **SM-2**: Manual parent actions per week (grants, rule edits, adjudications) — down vs the pre-pilot
  dispatcher baseline. Validates FR-5, FR-30, FR-32.
- **SM-3**: Conflicts about limits per week (parent-reported tally) — down. Validates FR-1…FR-9, UJ-1.
- **SM-4**: Share of educational sessions started unprompted by the child — up. Validates FR-20…FR-26.
- **SM-5**: Knowledge progress across the five directions — up (Tutor-assessed, parent-visible).
  Validates FR-25.

**Qualitative gates:** both children keep using it unprompted for the month; the parent would recommend
it to another parent.

**Counter-metrics (do not optimize)**
- **SM-C1**: Question accuracy rate — must not be inflated by making questions trivial.
- **SM-C2**: Session length / count — must not be maximized for its own sake (farming loop).
- **SM-C3**: Parent engagement minutes — must not grow; more parent time is a failure, not a feature.

## 8. Open Questions

1. Mandatory-vs-self-chosen goal conflict rules (PR-10) — resolve before pilot.
2. Access to an UNCLASSIFIED educational resource while its reclassification awaits an answer (PR-04)
   — revisit during pilot.
3. Permission split for profile editing between parent and child.
4. Supervised/MDM mode per device (OQ-016) — architecture.
5. Policy-apply latency target (OQ-034) — architecture.
6. Accessibility needs for both children (OQ-029) — observe during pilot.
7. Backup/restore of home server (OQ-032) — operations, before pilot.

## 9. Assumptions Index

- FR-12 — re-prompt cap ≈ 2 per question, then voided without penalty.
- FR-23 — nightly consolidation = distil day → memory + plan next day + repetitions; no child-facing
  work runs inside it. Scope stated from owner's "ночной джоб обновляет память репетитора"; exact
  contents to architecture.
- FR-18 — "~5×/day" is the owner's stated cadence; exact schedule is architecture's choice.
- FR-13 — iOS manual-grant variant of UJ-1: the child can still answer questions on iPhone and see
  results; the credit lands via Administrator. (If the owner prefers the loop itself Windows-only,
  amend FR-13.)
- FR-33 — declared TV/console spends are recorded in the child's Balance by the child's own action in
  the app.
- SM-2/SM-3 — "manual action" and "conflict" counting methods defined at pilot start, not before.
- Baseline collection (screen-time statistics) happens in the week before pilot.
