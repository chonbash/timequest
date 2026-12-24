# Journeys — TimeQuest Family MVP PRD
Owner-narrated 2026-12-22, confirmed same day. Folded into prd.md §2.3 as UJ-1..UJ-3.

## UJ-1. The Child buys back the evening with one correct answer

- **Persona + context:** The Child (grade 9, OGE ahead). Homework is done; they want the rest of the
  evening on their own devices.
- **Entry state:** his entertainment balance is exhausted. Device: his iPhone or notebook — whichever is
  nearer.
- **Path:**
  1. He opens an entertainment app and hits the block screen.
  2. From the block screen he opens TimeQuest and gets one question. Answer time = time adequate to the
     question plus a couple of minutes.
  3. Correct answer credits **+15 minutes** (grant unit is a configurable setting). He may keep
     answering for more.
  4. Alternative path: he walks up to his father — "I did the dishes" — and the father grants 15 minutes
     manually.
- **Platform note [owner decision 2026-12-22]:** on devices with the first-party agent (Windows) the
  automatic question loop and 15-minute grants work end to end. On iOS the MVP enforces daily rules and
  the owner grants short increments **manually** (as he already does today with Screen Time's
  ask-for-more-time). Minute-level automatic grants on iOS via the product's own shield is an
  architecture/pilot candidate, not an MVP promise.
- **Climax:** the block lifts; the remaining minutes are visible as a countdown he controls.
- **Resolution:** he spends the minutes; when they end, the block returns without an argument.
- **Edge case:** a wrong answer credits nothing and costs nothing beyond the time spent answering.

## UJ-2. Dad reads the week in two minutes on Saturday

- **Persona + context:** the owner, end of the working week, wants to know how the household ran.
- **Entry state:** parent web app in Safari on his iPhone, signed in with a passkey (Face ID). Two
  administrators (owner and spouse), each with their own passkey.
- **Path:**
  1. Opens the parent web app.
  2. Sees a chart of entertainment time spent, per Child.
  3. Adds time with a button (manual grant).
- **Climax:** the whole week is legible on one screen, no drill-down.
- **Resolution:** he adds time or closes the tab. Nothing waits for him.
- **Edge case:** pending adult decisions (reclassification, dispute) are visible here without turning the
  screen into a queue.

## UJ-3. The server dies on a Tuesday evening

- **Persona + context:** Synology down or village internet down. Nobody told the children.
- **Entry state:** each device has the daily quota downloaded (pushed at device start and refreshed
  ~5 times/day) and knows its last balance.
- **Path:**
  1. Connection is lost. The device keeps honouring its last-known balance.
  2. The **base daily allotment continues to work autonomously** — the guaranteed minutes still burn.
  3. **Earning extra time is impossible during the outage** — the question loop needs the server.
  4. When the known balance runs out, entertainment is blocked until connectivity returns / the next
     day's quota arrives.
- **Climax:** the rule holds with no server — the failure never becomes a loophole, and never becomes
  the child's punishment beyond the known balance.
- **Resolution:** on reconnect the device re-syncs; the incident appears in the weekly summary as an
  enforcement/degradation note, not a silent gap.
- **Edge case:** a learning session interrupted by the outage ends as "assessment not possible", never
  NO_EFFORT (brief invariant).

## Offline model (agreed wording)

- Daily quota is pushed to each device at start and refreshed ~5×/day.
- Offline: last-known balance (base + banked earned) is honoured; base burns normally; earning disabled.
- Exhaustion during outage → block until quota can be refreshed.
- The former brief phrase "~24 hours offline then block" is superseded by this model.

## Form factor (owner decision 2026-12-22)

- Child, iOS: native app (block screen, question sessions where applicable, shield extension).
- Child, Windows: first-party agent + browser-based sessions.
- Parent: web app + passkey (Face ID in Safari on the owner's iPhone). No second native app.
- Notifications: Telegram bot (unchanged).
