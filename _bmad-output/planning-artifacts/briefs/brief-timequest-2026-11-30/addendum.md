# Addendum — TimeQuest Product Brief

Supporting depth for the brief. Not part of the brief's narrative; consumed by the PRD and architecture
workflows. Nothing here overrides a `[DECIDED]` item in `brief.md`.

---

## A. Owner decisions, recorded verbatim (2026-11-30)

Kept in the owner's own words for traceability. Wording is the source of truth for the brief's
`[DECIDED]` tags.

### A.1 Entertainment-time model — DECIDED, variant A

```
- Базовый дневной бюджет устанавливает родитель.
- Дополнительное время начисляется за выполнение образовательных заданий.
- Абсолютный дневной лимит устанавливает родитель.
- Бюджет является общим для всех подключённых устройств ребёнка.
- Ребёнок самостоятельно выбирает устройство и расходует доступное время.
- Правила настраиваются индивидуально для каждого ребёнка.
- Правила будней, выходных и каникул настраиваются отдельно.
- Образовательные ресурсы и необходимые средства связи не расходуют развлекательный бюджет.
```

### A.2 Educational model — DECIDED

```
Три источника образовательных целей: Parent-driven, Tutor-driven, Child-driven.
Все три механизма доступны обоим детям независимо от возраста.
Основная единица обучения — образовательная сессия.

ИИ-репетитор должен: определять текущий уровень знаний; создавать, сохранять и актуализировать
индивидуальный профиль обучающегося; формировать индивидуальную программу обучения на основании
профиля; объяснять материал; вести диалог; проверять понимание материала; выявлять пробелы в
знаниях; адаптировать сложность; учитывать историю обучения; обеспечивать непрерывность обучения
между образовательными сессиями.

Профиль обучающегося: возраст; образовательные цели; интересы; уровень знаний по предметам и темам;
освоенные темы; выявленные пробелы; типичные ошибки; индивидуальные особенности обучения;
предпочтительные форматы обучения; история образовательных сессий; динамика образовательного
прогресса; текущая индивидуальная программа обучения.

Профиль актуализируется по результатам каждой сессии и используется при планировании следующей.
Профиль сохраняется между сессиями, устройствами и перезапусками. Профили изолированы.
Родитель и ребёнок могут просматривать профиль и исправлять некорректные сведения в пределах
предоставленных полномочий (объём полномочий — OPEN).
Собирать только сведения, необходимые для образовательного процесса.
Вознаграждение начисляется за достижение установленного образовательного результата.
Правила определения результата и размера вознаграждения — требуют отдельного обсуждения (OPEN).
```

### A.3 Platforms — DECIDED / OPEN split

```
Целевой парк: iOS, Windows, macOS, Smart TV, игровые приставки.          [DECIDED: target park]
First Vertical Slice — первый работающий сквозной сценарий на одной платформе.   [DECIDED]
Family MVP — контроль на достаточном для семьи количестве устройств.             [DECIDED]
iOS и Windows — кандидаты на обязательное включение в MVP.             [candidate, not approved]
Окончательный состав платформ MVP — определить в Discovery по фактическим сценариям.  [OPEN]
```

### A.4 Success metrics — DECIDED set, values OPEN

```
Продолжительность развлекательного экранного времени.
Количество ручных действий родителя.
Количество конфликтов из-за ограничений.
Доля образовательных сессий, инициированных ребёнком самостоятельно.
Динамика знаний по образовательным направлениям.
Исходные и целевые значения пока не определены.
```

### A.5 Content sources — DECIDED sources, specifics OPEN

```
Школьная программа. Образовательные цели родителей. Индивидуальная программа ИИ-репетитора.
Интересы ребёнка. Предметы, источники материалов и методики — требуют согласования.
```

### A.6 Second owner batch — DECIDED, verbatim

```
Вопрос: объём репетитора в первом срезе.
Ответ: в первом срезе вообще тест. Роль ИИ подсказать направление решения.

Вопрос: что происходит, когда результата нет.
Ответ: б, но только один раз и не полную стоимость. Вообще можно сделать конфигурируемой
величиной для ребёнка. Если злоупотребляет — занижать до 0. Если единичная проблема — дать максимум.

Вопрос: как отличать развлечение от учёбы и связи.
Ответ: бесплатно только явный список.
```

Reading applied to the brief: the slice is an experiment; the AI hints at the direction of a solution
and does not tutor; charging is default-deny (later refined into the four-category model, A.7).

### A.7 Third owner batch — DECIDED, verbatim

```
1. Классификация ресурсов: ALWAYS_ALLOWED, ENTERTAINMENT, ALWAYS_BLOCKED, UNCLASSIFIED
(расходует бюджет; ребёнок может запросить изменение категории).
Ребёнок отправляет запрос на переклассификацию. Родитель обрабатывает асинхронно, группирует ресурсы.
ИИ может рекомендовать категорию. ИИ не может самостоятельно изменять постоянную политику доступа.
Автоматический временный доступ к неклассифицированному ресурсу не утверждён.
Содержимое списков — настройка семьи, не Product Brief.

2. Результаты сессии: ACHIEVED, PARTIALLY_ACHIEVED, NOT_ACHIEVED_WITH_EFFORT, NO_EFFORT.
Повторное вознаграждение за освоенный материал — отдельный случай.
Неуспешная сессия — не злоупотребление автоматически.
Количество последовательных неудач — не достаточное основание для отказа.
Правила частичного вознаграждения, повторного начисления и антизлоупотребления — настраиваемые,
прозрачные для ребёнка, корректируемые родителем.
Коэффициенты 1/3 и пороги неудач — НЕ утверждены.

3. Этапы: First Vertical Slice (8 шагов, один ребёнок и одно устройство допускается),
Family Pilot (реальная эксплуатация; самостоятельность, образовательная ценность, ручные действия,
соблюдение ограничений, доступность образования, принятие детьми; длительность OPEN),
Family MVP (состав определяется Discovery).

4. Настраиваемые параметры (не константы брифа): базовый бюджет, потолок, полное и частичное
вознаграждение, правила будней/выходных, образовательные направления, списки ресурсов, расписание.

5. Focus Discovery: память репетитора, жизненный цикл профиля, индивидуальная программа, цели,
диагностика, форматы сессий, критерии прогресса, самостоятельность ребёнка, сценарии родителя,
функциональные границы MVP.
```

Supersession note: A.6's "decaying to zero on repeated failure" is superseded by A.7 — a failure count
alone is no longer grounds for denial; anti-abuse must be a configurable, transparent mechanism, and
NO_EFFORT (behaviour, not a counter) is the only outcome that pays nothing by definition.

### A.8 Fourth owner batch — DECIDED, summary (2026-11-30)

Full wording captured in `.memlog.md` entries 36–44; headline items: reaffirmed that consecutive
failures are not abuse per se; unclassified-educational-resource access stays OPEN without asserting
automatic unblocking; Slice and MVP have different boundaries and slice limits do not carry into the
MVP; MVP candidates (both children, basic adaptive tutor, learner profile, memory between sessions,
learning plan) removed from Beyond-MVP; five learning formats with activity/verification separation;
five memory entities (Learner Profile, Knowledge Profile, Learning History, Learning Plan, Session
Context) with no algorithm/data-model detail at brief stage; minimal-entry + continuous diagnostics;
autonomy matrix with no per-session parent pre-approval; fifth outcome ASSESSMENT NOT POSSIBLE never
auto-classified as NO_EFFORT; six learner JTBD added; age must not be used to infer traits; next
Discovery topics: learning plan, progress criteria, parent scenarios, MVP boundaries.

### A.9 Fifth owner batch — DECIDED / PROPOSED split (2026-11-30)

DECIDED items:

```
Learning Plan: репетитор автономно формирует и актуализирует программу в рамках действующих целей;
без подтверждения родителя меняет порядок тем, сложность, формат, назначает повторения, проводит
дополнительную диагностику, формирует следующие задания; не может отменять обязательные цели родителя.
Ребёнок создаёт и отменяет свои необязательные цели. Родитель управляет обязательными целями и
отклоняет необязательные. Репетитор объясняет ребёнку причины выбора темы/задания/повторения.

Progress: пять направлений (Knowledge Acquisition, Retention, Application, Independence,
Error Reduction); результат сессии, вознаграждение и долгосрочный прогресс разделены; вознаграждение
за сессию не зависит от будущей проверки удержания; шкалы, интервалы и критерии освоения — в PRD.

Parent experience: просмотр баланса/прогресса/профиля/программы; управление целями и правилами;
обработка запросов переклассификации; разрешение споров; разовые исключения; автоматическая
еженедельная сводка на ребёнка; обязательные ежедневные действия не требуются; уведомления о сбое
механизма контроля и о недоступности необходимого образовательного ресурса; приоритизация и доставка
уведомлений — в PRD.

Educational subsystem of proposed MVP: входная и непрерывная диагностика; профиль; долгосрочная
память; индивидуальная программа; адаптация сложности; генерация индивидуальных заданий; генерация
объяснений; задачи с подсказками; свободный образовательный диалог; проверка понимания; оценка
прогресса; актуализация профиля и программы. Без ограничений набором готовых заданий и форматами с
однозначной проверкой. Обучение без вознаграждения возможно. Доступ к репетитору не зависит от
остатка бюджета. Голос и долгосрочное проектное обучение — исключены из предлагаемых границ MVP.

Platforms: статистика экранного времени не блокирует бриф; сбор базовой статистики обязателен до
Family Pilot; риск переключения на неподконтрольные устройства сохранён (PR-11).
```

PROPOSED items (explicitly marked by the owner as proposed, awaiting sign-off with the brief):

```
Family MVP: поддержка обоих детей; iOS; Windows. macOS/TV/консоли — целевой охват; очерёдность
автоматизации — в PRD.
```

Open questions left by the owner: conflicts of mandatory vs self-chosen goals; access to
unclassified educational resources while a request is pending; pilot duration.

---

## B. Reward models — history and current shape

Historical options that were on the table (kept for the record; superseded by the four-outcome model
in A.7 where they conflict):

| Option | Mechanism | Strength | Failure mode | Status |
|---|---|---|---|---|
| B1 Final achievement only | Reward paid when the session's target is met | Clearest link "result → time" | Honest effort that misses the bar earns nothing; drives cheating and refusal | Rejected by owner |
| B2 Verified participation | Reward for a completed session with demonstrated engagement | Predictable, low conflict | Rewards attendance only | Rejected standalone |
| B3 Participation + progress, achievement as multiplier | Base payment for verified progress, bonus on the target | No punishment loop | More rules to explain | Superseded by four-outcome model |
| B4 Weekly goal settlement | Reward settles against the weekly programme | Smooths variance | Feedback too slow for a visible daily balance | Not chosen |

The mechanical table proposed earlier (1/3 share, once-per-day scope, three-strike decay) was **not
approved** and is retained only as an illustrative example of what "configurable parameters" could look
like. Current DECIDED shape: four outcomes, configurable partial-reward and anti-abuse rules, visible
to the child, adjustable by the parent; failure count alone never denies a reward; a failed session is
never automatically abuse.

The open design problem carried into Discovery: what observable signals distinguish
NOT_ACHIEVED_WITH_EFFORT from NO_EFFORT per session format, without nightly parent adjudication
(risk PR-09).

## C. Tutor scope — build / integrate / narrow

| Option | What it means | Effort | Product consequence |
|---|---|---|---|
| C1 Full adaptive tutor | Everything in A.2 built in-house | Highest; a second product | Time to value measured in months; assessment quality gates the whole loop |
| C2 Integrate an existing tutoring product | Use an external tutor/curriculum, keep the time economy ours | Medium | Parent involvement or licensing; the child's data leaves the household; limited control over assessment |
| C3 Narrow verifiable core, growing | A few topics with deterministic checks; AI hints and explains; reward decided on verifiable output | Lowest | Fastest slice; richness grows from real sessions |

`[DECIDED]` The slice uses something narrower than C3: the AI only suggests the direction of a solution.
C1 remains the product direction once the loop is proven. The Phase 0 logic PoC (`13/13`, LOGIC-ONLY)
covers deterministic checking and adaptivity separation, not free-text grading or dialogue quality.

## D. Classification — superseded by the four-category model (A.7)

The earlier "explicit free list, default charged" model was refined by the owner into four categories
(ALWAYS_ALLOWED / ENTERTAINMENT / ALWAYS_BLOCKED / UNCLASSIFIED, with UNCLASSIFIED charging and
child-initiated reclassification requests). The temporary-access proposal drafted here before that
decision is **not approved** — the owner explicitly left automatic temporary access open. What stands
from this section: the classification of a resource must be visible on the device the child is using,
not buried in a parent console; and a school resource stuck in UNCLASSIFIED-charging until the parent
answers is tracked as risk PR-04, to be revisited during the Family Pilot.

## E. Facts still needed from the household (not technical questions)

- Devices actually used for entertainment, per child, with hours per week today.
- Where entertainment happens in the evening; which device ends the day.
- Current arrangement: native parental controls, verbal rules, nothing.
- Who else in the household makes or breaks the rule.
- Which learning resources must stay free (school platform, messaging with teachers, calls home).

## F. The slice as a test — what must be designed before it runs

The owner's decision that the slice is a test changes what "done" means: no feature list, a hypothesis
and a stop condition. Proposed shape `[PROPOSED]`:

| Element | Proposal |
|---|---|
| Duration | 2 weeks of ordinary family life, not a demo script |
| Subject | one child on one platform |
| Hypothesis | the loop holds without daily parental action and the child does not fight it |
| Pass | the child uses the balance unprompted; the parent performs no action after setup except genuine exceptions; enforcement actually stops entertainment |
| Fail | the parent intervenes daily, or the child bypasses the limit, or the free list blocks schoolwork |
| What it cannot prove | learning outcomes, the tutor, the second child, the second platform, TV and consoles |

`[PROPOSED]` Run the mechanics with Child B first because her acceptance is easier to obtain and the loop
must be proven before it is defended; then run acceptance with Child A, who is the reason the system
can fail. One child on one device satisfies the owner's "one child end to end" boundary; the second run
is a second slice, not a parallel track.

## G. Questions this brief cannot answer alone

Carried as `[OPEN]`, not as assumptions:

- The legal basis for processing a child's learning profile (OQ-001, invariant C6 of the Phase 0
  decision).
- Whether the household accepts any form of supervised device (OQ-016) — relevant only if a platform
  needs it to enforce.
- Budget for Apple membership, LLM usage and hardware (OQ-023).
