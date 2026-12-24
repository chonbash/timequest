---
title: "Product Brief: TimeQuest"
status: approved
created: 2026-11-30
updated: 2026-12-22
owner: chonbash
---

# Product Brief: TimeQuest

**Status legend:** `[DECIDED]` — confirmed by the product owner. `[PROPOSED]` — recommendation awaiting
the owner's decision. `[OPEN]` — no decision yet. `[HYPOTHESIS]` — assumption to be validated with the
family, not a fact.

**Inputs:** `research/feasibility/22-feasibility-decision.md`, `23-bmad-handover.md`, owner answers
recorded in `.memlog.md`. Phase 0 evidence statuses (`BUILD VERIFIED`, `RUN 1 ONLY`, `LOGIC-ONLY`,
`BLOCKED`) are evidence, not requirements. Technical enablers EN-01…EN-17 are candidates, not scope.

---

## Executive Summary

TimeQuest turns entertainment screen time into a budget the family can see, explain and adjust. A child
receives a base daily entertainment allotment from the parent; it burns every day and does not carry
over. The child can earn extra time through educational sessions: earned time stacks on top of the base
with no ceiling, banks across days and does not burn. The budget is shared across the child's connected
devices — simultaneous use of several devices counts as one hour — and the child chooses where to spend
it. Every resource the child touches has a category, and the categories are visible to the child.
`[DECIDED, refined 2026-12-22]`

The product serves two outcomes at once: the child gets a predictable, fair rule instead of a nightly
negotiation, and the parent stops acting as a dispatcher who has to switch things on and off every
evening. `[DECIDED]`

Learning happens in educational sessions with an AI tutor that remembers the learner between sessions,
keeps an individual profile and learning plan, and adapts. Session outcomes are four honest states —
achieved, partially achieved, not achieved with real effort, no effort — plus an explicit "assessment
not possible" state; the reward rules are configurable, transparent to the child and adjustable by the
parent. `[DECIDED]`

Validation runs in three stages with different functional boundaries at each: a First Vertical Slice (a
narrow end-to-end test — unambiguous result checking, the AI only hints at a solution), a Family Pilot
(real operation in the household), and the Family MVP — both children on iOS and Windows `[PROPOSED
platform set]`, with a full educational subsystem: entry and continuous diagnostics, the learner
profile, long-term memory, the individual learning plan, adaptive difficulty, generated tasks and
explanations, free educational dialogue, understanding checks, and progress assessment across five
directions. `[DECIDED content / PROPOSED platforms]`

TimeQuest is a family educational platform with entertainment-time management. It is not a device
management system, not a surveillance tool, and it does not promise that limits cannot be bypassed.
`[DECIDED]`

---

## The Problem

Entertainment content is designed to be endless, and it competes directly with schoolwork for the same
hours. Today the family handles this with ad-hoc parental controls, verbal agreements and repeated
negotiation. Each of those fails in a different way:

- per-device limits do not describe the family's real rule ("your time", not "this iPad's time");
- the parent becomes the daily operator: approving, extending, arguing, remembering;
- the rule is invisible to the child, so every limit feels arbitrary and every extension feels like a
  favour won by pressure;
- nothing in the loop rewards effort, so time spent learning and time spent watching look identical to
  the child's account;
- the child learns that the way to get more time is to negotiate harder, not to do something useful.

The cost of the status quo is not only wasted hours. It is recurring conflict, a parent in an
administrative role they did not ask for, and a child who experiences limits as an imposition rather
than as a rule they can work with. `[HYPOTHESIS — to be validated in the family interviews; the problem
statement is inherited from Phase 0 handover §3.1]`

---

## Who This Serves

- **Child A, 15.** Oldest learner in the first version. `[DECIDED: target user]` Autonomy needs and
  willingness to test limits are individual traits, not consequences of age: the product must earn each
  child's acceptance individually, and acceptance is validated per child, not inferred from the
  birthday. `[DECIDED correction, 2026-11-30]`
- **Child B, 12.** Second learner. `[DECIDED: target user]` Same rule: her needs are discovered with her,
  not assumed from her age.
- **Parents — two administrators (owner and spouse).** Either may decide overrides and disputes.
  `[DECIDED 2026-12-22]` They set the budget and rules, assign mandatory goals, classify resources,
  resolve disputes, and receive a summary. Their success condition is fewer actions and fewer arguments
  per week, not more control. `[DECIDED]`
- **The family as a group on shared devices** (LG TV, PlayStation 5). No automation exists there: the
  child self-declares the spend against their own balance; the parent does not approve per session.
  `[DECIDED 2026-12-22]`

---

## Needs and Jobs To Be Done

**Child / learner**

1. When my time runs out, I want to know why and exactly what I can do to get more.
2. I want to decide myself where and when to spend my time, not be told which device is allowed.
3. I do not want the limit to get in the way of schoolwork or of reaching my parents.
4. I want to see that the rule applies to me fairly, and that my progress is visible to me too.
5. I want to be trusted with my own learning goals, not only handed tasks.
6. When I hit a resource the system does not know, I want to ask for it to be reclassified and get an
   answer, not a silent wall. `[DECIDED]`
7. When I do not understand material, I want it explained until I do. `[DECIDED]`
8. When I am stuck, I want a hint that shows the direction, not the answer. `[DECIDED]`
9. I want to learn at my own pace, without being dragged by a class timetable. `[DECIDED]`
10. When I come back to learning, I want to continue where I left off, not start over. `[DECIDED]`
11. I want to understand my own educational progress — what I mastered, what is weak, what changed.
    `[DECIDED]`
12. I want to study topics that interest me, not only assigned ones. `[DECIDED]`

**Parent**

13. I want the rule to hold without me touching anything every day.
14. I want to be able to explain the rule in one sentence, and have the child see the same rule.
15. I want evidence that the learning is real, without reading my child's messages or watching the screen.
16. I want an exception path for the real cases (illness, travel, a school deadline) that does not
    require renegotiating the whole system.
17. I want to handle classification requests in my own time, in batches, not interrupted mid-evening.
    `[DECIDED]`
18. I do not want to become the dispatcher of the household.

---

## The Solution

### Entertainment-time model `[DECIDED, refined 2026-12-22]`

- A **base daily allotment** is set by the parent. It is the unconditional daily grant, it **burns at
  the end of each day and does not carry over**.
- **Earned time** is awarded for completing educational sessions. It stacks on top of the base with **no
  ceiling**, **banks across days and does not burn**.
- One balance per child: **simultaneous use of several devices counts as one hour** (no double
  counting).
- The child chooses the device and spends the available time.
- Offline behaviour: a device works without the server for **~24 hours**, then blocks until it reaches
  the server again. `[DECIDED 2026-12-22]`
- Rules are configured per child.
- Weekday, weekend and school-holiday rules are configured separately.
- A configurable entertainment schedule (time windows) exists per family setup.

### Resource classification `[DECIDED]`

Every resource the child can touch belongs to exactly one of four categories:

| Category | Behaviour |
|---|---|
| **ALWAYS_ALLOWED** | Use does not consume the entertainment budget (school platforms, communication) |
| **ENTERTAINMENT** | Use consumes the entertainment budget |
| **ALWAYS_BLOCKED** | Use is forbidden regardless of balance |
| **UNCLASSIFIED** | Use consumes the budget; the child may request reclassification |

- The child can submit a reclassification request for any resource. `[DECIDED]`
- The parent handles requests asynchronously and can group resources when assigning categories.
  `[DECIDED]`
- AI may recommend a category for a resource. `[DECIDED]`
- AI may **not** change standing access policy on its own. `[DECIDED — invariant]`
- Access to unclassified **educational** resources while a request awaits the parent remains `[OPEN]`;
  no automatic unblocking is asserted. `[DECIDED stance on how to treat the question]` (risk PR-04).
- The concrete contents of the lists are defined during family setup, not in this brief. `[DECIDED]`

### Educational model `[DECIDED]`

Three sources of educational goals, all available to both children regardless of age:

- **Parent-driven** — the parent defines the goals (mandatory goals).
- **Tutor-driven** — the AI tutor forms goals from a knowledge diagnostic.
- **Child-driven** — the child proposes goals.

The unit of learning is an **educational session**.

**Learning formats** `[DECIDED, updated 2026-12-22]`: the product concept supports testing, problem
solving with hints, material explanation, dialogue with the AI tutor, understanding checks, and
**spoken-English voice practice (a must — the OGE/EGE speaking component)**. The Family MVP is **not**
limited to formats with deterministic checking. Long-term project-based learning is `[OPEN]`.
Educational focus: OGE/EGE exam preparation with parent/teacher-driven tasks, not tied to a fixed school
curriculum. `[DECIDED 2026-12-22]`

**Activity vs verification** `[DECIDED]`: educational activity and result verification are separate.
Activity can happen without any reward; reward accrues only after the result is assessed, according to
the rules in force.

**Diagnostics** `[DECIDED]`: a combination of minimal entry diagnostics and continuous diagnostics. No
long mandatory test before learning may begin — the child can earn from early sessions. The knowledge
level is refined by every session. When evidence is missing or contradictory, the tutor runs additional
diagnostics.

### AI tutor memory `[DECIDED]`

Five logical entities (a product decomposition, not a data model):

| Entity | Holds |
|---|---|
| **Learner Profile** | individual characteristics of the learner |
| **Knowledge Profile** | current knowledge state by subject and topic |
| **Learning History** | history of educational events |
| **Learning Plan** | the individual learning programme |
| **Session Context** | context of the current session |

- The tutor preserves significant learning outcomes between sessions. `[DECIDED]`
- The tutor updates the knowledge profile and the learning plan after each session. `[DECIDED]`
- Corrected or erroneous data must not drive further learning after correction. `[DECIDED]`
- A long break does not reset the profile; after a break the tutor verifies knowledge currency and
  adjusts the plan if needed. `[DECIDED]`
- Number of stored sessions, memory algorithms, physical data model and storage technology are out of
  scope for the brief. `[DECIDED — excluded]`

The learner-profile content agreed earlier stands `[DECIDED]`: age; educational goals; interests;
knowledge level by subject and topic; topics mastered; identified gaps; typical mistakes; individual
learning characteristics; preferred formats; session history; progress dynamics; the current individual
programme. Profiles persist across sessions, devices and restarts and are isolated per learner. Parent
and child can view the profile and correct incorrect entries within their permissions — the permission
split is `[OPEN]`.

Only data needed for the educational process is collected. `[DECIDED — invariant]`

### Session outcomes and reward `[DECIDED]`

Every session attempt ends in exactly one of:

| Outcome | Meaning |
|---|---|
| **ACHIEVED** | The educational goal was reached |
| **PARTIALLY_ACHIEVED** | The goal was reached in part |
| **NOT_ACHIEVED_WITH_EFFORT** | The goal was missed, but the learner worked on the task |
| **NO_EFFORT** | The learner made no attempt |
| **ASSESSMENT NOT POSSIBLE** | The result could not be assessed due to uncertainty, an interruption, or a technical failure |

- "Assessment not possible" is a distinct state and is **never** classified as NO_EFFORT
  automatically. `[DECIDED — invariant]`
- Re-earning on already-mastered material is a separate case (repeat reward). `[DECIDED]`
- A failed session is **not** automatically abuse. `[DECIDED — invariant]`
- A sequence of failed sessions is, by itself, **not** abuse and not sufficient grounds to deny a
  reward. `[DECIDED — invariant, reaffirmed]`
- Partial-reward rules, repeat-earning limits and anti-abuse mechanisms are configurable, transparent to
  the child, and adjustable by the parent. `[DECIDED]`
- Specific coefficients and failure-count thresholds are **not** approved; they are family settings.
  `[DECIDED]`

The intent the owner protects: a child who honestly worked is never punished, and a child who farms the
minimum never gets a free ride — but the line between the two is drawn by a visible, configurable rule,
not by a nightly judgement call.

### Child autonomy `[DECIDED]`

The child, independently and without prior parent confirmation per session:

- chooses topics of interest;
- starts educational sessions;
- chooses among available learning formats;
- proposes own educational goals;
- disputes an assessment result.

The AI tutor: forms the individual learning plan, adapts difficulty, keeps the profile current,
explains assessment results, and re-checks on a dispute. `[DECIDED]`

The parent: assigns mandatory educational goals, sets entertainment-time rules, sets reward rules, may
reject educational goals, and resolves disputes. `[DECIDED]`

Conflicts between mandatory and self-chosen goals are `[OPEN]`.

### Learning plan governance `[DECIDED]`

The AI tutor forms and updates the individual learning plan autonomously within the goals in force.
Without parent confirmation the tutor may: change topic order, adapt difficulty, change the learning
format, schedule repetitions, run additional diagnostics, and produce the next tasks. The tutor may
**not** cancel mandatory goals assigned by the parent.

- The child may create and cancel own optional goals.
- The parent may assign, change and cancel mandatory goals, and may reject optional goals.
- The tutor must explain to the child **why** this topic, task or repetition was chosen — every
  recommendation carries a visible reason.

### Educational progress `[DECIDED]`

Progress is assessed along five directions:

| Direction | Meaning |
|---|---|
| **Knowledge Acquisition** | new material is absorbed |
| **Knowledge Retention** | knowledge survives time |
| **Knowledge Application** | knowledge transfers to new tasks |
| **Independence** | tasks done without hints |
| **Error Reduction** | recurring mistakes decline |

Three things are deliberately separate: the **session result** (what happened today), the **reward**
(what today pays), and the **long-term progress** (what the five directions show).

- Reward for a completed session must **not** depend on a future retention check. `[DECIDED — invariant]`
  A child earns on the day's assessed outcome; retention feeds the progress view, never a clawback.
- Scales, re-check intervals and topic-mastery criteria are defined in the PRD. `[deferred by owner]`

### Parent experience `[DECIDED]`

The parent can: view each child's current balance; view educational progress, the learner profile and
the learning plan; manage educational goals; manage time and reward rules; handle reclassification
requests; resolve disputed assessments; create one-off exceptions.

- An automatic **weekly summary per child** is produced. `[DECIDED]`
- **No mandatory daily parent actions.** `[DECIDED — invariant]`
- Automatic notifications to the parent: a failure of the entertainment-time enforcement mechanism, and
  inability to reach a needed educational resource. `[DECIDED]`
- Notification prioritisation and delivery rules are defined in the PRD. `[deferred by owner]`

### Validation stages `[DECIDED]`

**1. First Vertical Slice** — the first end-to-end functional scenario, a test with narrow functional
boundaries `[DECIDED]`:

1. the entertainment budget is exhausted;
2. the entertainment resource is unavailable;
3. the child completes an educational session;
4. the AI suggests the direction of a solution without giving the answer;
5. the system assesses the outcome;
6. additional time is awarded;
7. the child uses the entertainment resource;
8. when the time ends, the restriction returns.

One child and one device are permitted. The slice uses tasks with unambiguous result checking; the AI
only hints at the direction of a solution. **These limits belong to the slice only and do not carry over
to the Family MVP.** `[DECIDED]`

**2. Family Pilot** — real operation in the household, testing: the child's independence, educational
value, reduction of manual parent actions, enforcement of limits, availability of educational resources,
acceptance by the children. Duration `[OPEN]`.

**3. Family MVP** — the minimal version that solves the family's core problem. Proposed boundaries in
`Scope — Stage Boundaries`; final agreement pending owner sign-off `[PROPOSED]`.

### Configurable parameters, not product constants `[DECIDED]`

Base daily allotment, full reward size, partial reward size, weekday/weekend rules, educational areas,
allowed-resource lists, entertainment schedule — all are family settings. The brief deliberately does
not fix their values, and their absence does not block this brief.

### Platforms

Target device park `[DECIDED, confirmed 2026-12-22]`: iPhone 14 Pro, iPhone 17, Windows notebook
(Win11 Pro), Windows desktop (Win11 Pro), MacBook M2 Pro 16, LG Smart TV, PlayStation 5. Jurisdiction:
family, server and children's data all in RF. `[DECIDED]`

Deployment facts `[DECIDED 2026-12-22]`: control plane runs on the household Synology DS1520+ with
Docker; the tutor LLM runs on **local models** on the owner's MacBook Pro M5 Max 128GB — children's
data never leaves the home; remote access via Keenetic port forwarding (existing pattern); parent
notifications via a Telegram bot. Apple Developer Program will be purchased; iOS distribution is
family-only (Ad Hoc/TestFlight). Current enforcement: Apple Screen Time is active on the iPhones —
TimeQuest must define coexistence/migration so two enforcement layers do not conflict.

Family MVP platform set — **PROPOSED** (owner marked it PROPOSED, not DECIDED): both children
supported, on iOS and Windows. macOS, Smart TV and consoles remain in the target product scope; the
automation order for additional platforms is defined in the PRD.

Exact screen-time statistics are **not required to finish this brief** `[DECIDED]`, but collecting
baseline usage statistics **before the Family Pilot is required** `[DECIDED]`. The risk that a child
switches to an uncontrolled device stays open as risk PR-11.

---

## What Makes This Different

- **One balance per child, not one limit per device.** The rule the family states is the rule the
  product enforces. `[DECIDED]`
- **Four honest session outcomes plus an honest "cannot assess", instead of pass/fail.** Effort without
  a result is a named state with its own reward path, not a zero; a system failure is never the child's
  fault. `[DECIDED]`
- **Learning that continues between sessions.** The tutor remembers, the plan carries forward, a break
  does not erase progress. `[DECIDED]`
- **Three ways to get goals, including the child's own, with no per-session permission.** Autonomy is
  the default; the parent sets rules and vetoes goals, not every click. `[DECIDED]`
- **A child-initiated path out of every uncategorised wall.** The child can always request
  reclassification; the parent answers asynchronously. `[DECIDED]`
- **Transparent by default.** The child sees the balance, the rules, the categories and the reward
  parameters; the parent sees a summary, not a surveillance feed. `[DECIDED principle]`
- **Graceful degradation instead of all-or-nothing.** Devices without automation stay in the loop
  through parent confirmation rather than dropping out of the system. `[PROPOSED]`

Honest limits: there is no technical moat. The advantage is the product model and the family's
willingness to keep using it. `[PROPOSED]`

---

## Product Principles

Owner-stated `[DECIDED]`: Product First · Reuse First · Time to Value · MVP First · Progressive
Validation · minimise daily parent involvement · rules transparent to the child · educational value
rather than formal completion.

Derived from the decisions above `[PROPOSED]`:

- A rule the child cannot explain back to a friend is a badly designed rule.
- No punishment loops: a day without learning reduces earned time; it does not remove the base budget,
  and it does not take back a payment already earned.
- Any judgement about the child's effort must come from a published, configurable rule visible to the
  child — never from a nightly adjudication by the parent.
- Every metric the parent sees must be something the child could also see.
- If an assessment is uncertain, the product says so and builds no consequence on it.
- A school resource or a communication channel that fails because of the product is a defect, not a
  configuration error.
- The child is treated as an individual, not as an age cohort: acceptance, autonomy and honesty are
  established with each child separately.

---

## Key User Scenarios

1. **The slice scenario** (canonical, 8 steps) — see Validation stages. `[DECIDED]`
2. **An honest attempt that fails.** The session ends as NOT_ACHIEVED_WITH_EFFORT; the configured
   partial reward applies; the child sees why and what would count next time. `[DECIDED; values are
   family settings]`
3. **The server died mid-session.** Assessment is impossible; the child sees that state, not NO_EFFORT;
   the session can be resumed or fairly closed. `[DECIDED as invariant; UX OPEN]`
4. **A dispute.** The child disputes an assessment; the tutor re-checks and explains; if unresolved, the
   parent decides. `[DECIDED]`
5. **Self-chosen topic.** The child picks a topic of interest, starts a session, chooses the format
   freely; the parent sees it in the summary and may reject the goal — but did not have to approve it
   first. `[DECIDED]`
6. **Back after holidays.** No profile reset; the tutor verifies what survived and adjusts the plan.
   `[DECIDED]`
7. **The uncategorised wall.** The child opens a new school site: it is UNCLASSIFIED and charging; the
   child requests ALWAYS_ALLOWED; the parent answers in a batch. What the child can do while waiting is
   `[OPEN — PR-04]`.
8. **A school deadline.** The parent tops up the base allotment for one evening without changing the
   model. `[PROPOSED]`
9. **A shared screen.** On the TV/console there is no automation: the child self-declares "I am
   spending X minutes from my balance" and the parent does not intervene per session; native TV timers
   apply. `[DECIDED 2026-12-22]`
10. **Repeat farming.** The child repeatedly requests sessions on mastered material; the repeat-earning
    rule applies visibly rather than silently. `[DECIDED as a case; mechanism OPEN]`

---

## Success Criteria

Measured over the Family Pilot `[DECIDED metric set; values OPEN — baselines are collected during the
pilot, not fixed in the brief]`:

| Metric | Direction |
|---|---|
| Entertainment screen time | down |
| Manual parent actions per week | down |
| Conflicts about limits per week | down |
| Share of educational sessions started by the child unprompted | up |
| Knowledge progress in the tracked areas | up |

Two qualitative gates matter as much as the numbers: both children keep using it without being forced,
and the parent would recommend it to another parent. `[PROPOSED]`

---

## Scope — Stage Boundaries

**Validation shape** `[DECIDED]`: Slice → Family Pilot → Family MVP, each with its own functional
boundary; slice limits do not bind the MVP.

**First Vertical Slice** `[DECIDED]`: the 8-step scenario, one child, one device, unambiguous result
checking, AI limited to directional hints.

**Family MVP — proposed boundaries** `[PROPOSED — owner asked to present for sign-off]`:

*Educational subsystem:*

- entry diagnostics and continuous diagnostics;
- the individual learner profile and long-term memory;
- the individual learning plan;
- adaptive difficulty;
- generation of individual educational tasks (the tutor is **not** limited to a pre-authored task set);
- generation of explanations;
- problem solving with hints;
- free educational dialogue (interaction is **not** limited to unambiguous-check formats);
- understanding checks;
- educational progress assessment (five directions);
- profile and learning-plan updates after sessions.

*Economy and access rules:*

- educational interaction may happen without any reward accrual;
- access to the AI tutor does **not** depend on the remaining entertainment budget.

*Excluded from the proposed MVP boundaries:* long-term project-based learning.
*Included by owner decision 2026-12-22:* spoken-English voice practice (OGE/EGE speaking) is a must
from the start — microphone capture and speech assessment enter the MVP educational subsystem.

*Platforms:* both children, iOS, Windows (see Platforms).

**Out of the first version** `[PROPOSED]`:

- full MDM enrolment and device wipe;
- automated control of TV and consoles beyond native limits;
- public App Store distribution;
- anti-bypass as a guarantee.

---

## Directions Beyond MVP

- macOS in the automated contour.
- TV and console integration where a native limit exists, with parent confirmation where it does not.
- Deeper tutoring beyond the proposed MVP boundary: broader subject coverage, richer diagnosis,
  long-term project-based learning (excluded from MVP, concept OPEN). Spoken practice is no longer a
  beyond-MVP direction — the owner moved it into the MVP on 2026-12-22.
- Family-level reporting and negotiated goals between parent and child.
- Reuse of the same engine by other families, if the owner ever chooses to go beyond the household.

---

## Risks and Hypotheses

**Product risks**

| ID | Risk | Mitigation direction |
|---|---|---|
| PR-01 | A teenager reads "learn to earn screen time" as childish and rejects the system (an individual trait — validate per child, not per age) | Child-driven goals, own format and topic choice, visible progress; validate with each child |
| PR-02 | Rewards are judged unfair because the assessment is wrong or gameable | Named outcomes incl. "assessment not possible"; no consequences on uncertain assessment; configurable visible rules |
| PR-03 | The adaptive tutor is a second product inside the product and consumes the whole effort | The owner's proposed MVP boundary includes the full educational subsystem (generated tasks, explanations, free dialogue) — scope and cost risk move to the PRD/stage-planning; the slice still proves the loop first |
| PR-04 | UNCLASSIFIED-charges-by-default blocks a school resource or a class chat until the parent answers | Fast asynchronous request path; temporary-access question stays OPEN by owner decision; revisit during pilot |
| PR-05 | Effort judgement becomes nightly adjudication by the parent despite the rules | Configurable parameters published to the child; parent adjusts rules, not cases |
| PR-06 | Shared TV/console attribution is unfair between siblings | Decide the model before promising family-wide coverage |
| PR-07 | Infrastructure failure looks like a broken rule and destroys trust | "Assessment not possible" as a first-class outcome; health signal, honest degradation |
| PR-08 | The system is experienced as surveillance, not as fairness | No hidden collection; child sees what the parent sees |
| PR-09 | Non-deterministic formats make effort/result assessment unreliable, rewards look arbitrary | Separate activity from verification; verify results in assessable ways even when activity is free-form |
| PR-10 | Mandatory and self-chosen goals collide and the child experiences the autonomy promise as hollow | Goal-conflict rules are OPEN; resolve before pilot |
| PR-11 | The child switches to a device outside the controlled contour, silently voiding the rule | Baseline statistics before the pilot (required); honest product stance — the rule covers the devices it can cover; uncontrolled-device usage visible in the weekly summary where detectable |
| PR-12 | TimeQuest and Apple Screen Time (already active on both iPhones) fight over the same enforcement and confuse the child | Define coexistence/migration explicitly before the slice; one owner of each rule at a time |
| PR-13 | Local-only models (owner decision, privacy-first) may assess spoken-English quality below OGE/EGE examiner level | Validate speech assessment against real exam samples early; degrade honestly ("assessment not possible") rather than misgrade |

**Technical risks carried from Phase 0**: R-01…R-12 in `22-feasibility-decision.md` §5 — file-level
blocking does not cover web entertainment; path rules are bypassed by copying; an already-running app is
not stopped; enforcement service failure degrades silently; iOS interval minimums prevent short grants;
iOS actual-time export is approximate; MDM raises cost and resistance; TV/console remain manual; one
maintainer; child-data legal basis; perceived surveillance.

**Hypotheses to validate with the family, not with code**: HYP-028 (parent sustains the daily load),
HYP-032 (child accepts an explainable system), HYP-031 (adaptivity reduces farming easy tasks),
HYP-021 (emergency unlock is needed and when), HYP-026 (manual TV/console flow is acceptable), HYP-017
(no existing product already covers the concept).

---

## Vision

In two to three years a household runs on one rule it can state out loud: entertainment time is a
budget, learning grows it, and nobody has to police it every night. The child's learning profile becomes
the family's shared record of real progress — useful at a parent-teacher meeting, useful when choosing
a school track, useful to the child as evidence that effort compounds.

If the model holds for this family, the same engine can serve other families without changing what
makes it work: an honest, explainable rule, a visible balance, and a tutor that adapts to the person
rather than to the timetable. `[PROPOSED]`

---

## Remaining Discovery Topics

The brief has no blocking gaps left. What remains open, each consciously `[OPEN]`:

1. Conflicts between mandatory and self-chosen goals (PR-10) — resolve before the Family Pilot.
2. Access to unclassified **educational** resources while a reclassification request is pending
   (PR-04; no automatic unblocking asserted) — revisit during the pilot.
3. Long-term project-based learning as a concept — excluded from proposed MVP, not rejected as a
   concept. (Voice moved into MVP by owner decision 2026-12-22.)
4. Family Pilot duration.
5. Permission split for profile editing between parent and child.
6. Supervised/MDM mode per device (OQ-016) — deferred to architecture; accessibility needs (OQ-029),
   backup stack (OQ-032), guests on shared devices (OQ-033), policy-apply latency (OQ-034) — deferred.
   Closed 2026-12-22: shared-device attribution, offline behaviour (~24h), banking of earned time
   (banks, no ceiling), approvers (two administrators).

Deferred to the PRD by explicit owner instruction: progress scales, re-check intervals and
topic-mastery criteria; notification prioritisation and delivery; automation order of additional
platforms; all numerical family-setup values.

## Sign-off

This brief is presented for product-owner approval. On approval: `status: approved` here, then the
standard next step is `bmad-prd` (the required gate of the planning phase). Until explicit approval,
`status: draft` stands and no downstream workflow starts.
