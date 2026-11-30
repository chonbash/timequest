# 09 — Gaming Console Feasibility (PlayStation, Xbox, Nintendo)

**Workstream:** F — Consoles
**Status:** DESK RESEARCH COMPLETE / ALL DEVICE PoCs BLOCKED
**Date:** 2026-11-30
**Researcher role:** Console Researcher (independent, Workstream F)
**Evidence range:** EVD-500…EVD-549 (this report uses EVD-500…EVD-522)
**Scope:** whether a household console can (1) restrict per child, (2) consume a per-child time
balance automatically, (3) report per-child usage, (4) not be trivially bypassed — on PS4/PS5,
Xbox One/Series, Nintendo Switch / Switch 2.

**Unknowns carried in (from `01-project-context.md`):** console family, model, generation and
firmware are **UNKNOWN**; children are 15 and 12; region is *likely* Russia but unconfirmed
(`OQ-013`). No console hardware is attached to the research workstation, so no PoC ran.

**Assumption (flagged, not evidence):** the household region is Russia. Regional availability of
PSN, Xbox/Microsoft Store and Nintendo eShop in Russia has changed repeatedly since 2022 and was
**not verified in this pass** — see §5. All enforcement claims below are vendor-documented behaviour
for supported regions.

---

## 1. Executive verdict

| # | Question | Status | Confidence | One-line answer |
|---|---|---|---|---|
| Q1 | Child accounts — documented creation and family group? | `DOCUMENTED` | High | All three vendors require a child account created with the child's real date of birth, attached to an adult family group (Sony family manager + guardian, Microsoft Family Safety organizer, Nintendo Account family group). |
| Q2 | Daily time limits with **per-day-of-week** schedules? | `DOCUMENTED` | High | Yes on all three: Sony "Playtime Duration and Playable Hours for every day or specific days of the week"; Microsoft per-day schedule or "Every day"; Nintendo "Set Days Individually". |
| Q3 | Can the limit **itself** be changed remotely (no console)? | `DOCUMENTED` | High | Yes on all three: Sony via `playstation.com/acct/family` + PlayStation Family app; Microsoft via `account.microsoft.com/family` + Family Safety app; Nintendo only via the Parental Controls app on a smart device (Switch 2 also on-console). |
| Q4 | Can a parent grant **extra time** remotely? | `DOCUMENTED` | High | Sony "Change Playtime for Today" (app/PS5); Microsoft "allow more time" in the schedule; Nintendo "extend today's play time limit by 5/15/30 min or turn it off for the day". |
| Q5 | Is any of this **automatable** via official API? | `UNSUPPORTED` | High | **No public API on any of the three.** Microsoft Family Safety team states "currently there is no public API for Family Safety"; Sony publishes no PSN/family API; Nintendo publishes no parental-controls API. |
| Q6 | **Usage stats** machine-readable? | `UNSUPPORTED` | High | Parents see playtime in-app/web (Sony, Microsoft, Nintendo weekly/monthly report); nothing is exposed as an official feed. Unofficial scrapers exist only for PSN. |
| Q7 | Do limits hold **offline**? | `PARTIAL` / `UNKNOWN` | Low | Sony documents offline child-profile limits as device-local (PS4). Microsoft implies dependence on a connected device; field reports say time limits stop enforcing offline. Nintendo: not documented as offline-capable. All `UNKNOWN` pending device test. |
| Q8 | Per-**user** accounting on a shared console? | `PARTIAL` | High | PlayStation and Xbox: limits and usage are per child account/profile. **Nintendo: "Parental Controls are set for the console, not each individual user"** — no per-child split at all. |
| Q9 | Can a child switch to an adult profile / guest? | `DOCUMENTED` | High | Yes where an adult profile is on the console and unprotected; Xbox/Sony PIN or passkey options are partial. Nintendo Switch 2 applies restrictions console-wide, which removes the profile-switch hole but also removes per-child fairness. |
| Q10 | Entertainment apps (YouTube/Netflix) limitable separately? | `PARTIAL` | Medium | Xbox: documented per-app limits under "Apps, features, and games". PlayStation: app restriction is by age level, not per-app time — `UNKNOWN` whether streaming apps are covered. Nintendo: per-title restrictions only for titles carrying an age rating. |

**Overall verdict (F): the console is a *supervised manual* platform, not an integrable one.**
Every vendor ships a genuinely capable first-party parental system: per-day schedules, remote
editing from phone/web, and remote one-off top-ups. None of them ships an API, a webhook, or an
export. A central wallet can therefore only *advise an adult*, and the adult performs a manual
top-up in the vendor app. `HYP-012` ("controlled programmatically per user via official APIs") is
**REFUTED for consoles**. Nintendo additionally fails the per-child requirement outright.

---

## 2. Mechanism map

### 2.1 PlayStation (PS4, PS5)

| Mechanism | What it is | Can / cannot |
|---|---|---|
| **Family Management / Playtime Settings** | Family manager or appointed guardian sets, per child: *Restrict Playtime* (Restrict / Do Not Restrict), *When Playtime Ends* (Notify Only / Log Out), *Playtime Duration* and *Playable Hours* "for every day or specific days of the week" (EVD-500) | Full per-day schedule. Applies to **both** PS5 and PS4 for the same child (EVD-500). |
| **Remote edit surfaces** | `playstation.com/acct/family` (web), PlayStation Family app, and on-console Settings → Family Management (EVD-500, EVD-503) | Limit editing is remote and does not need the console. Time zone must be set on the child account first, else playtime controls cannot be adjusted (EVD-500). |
| **Change Playtime for Today** | Family manager/parent/guardian grants extra time for the current day from the app or PS5; child can "Ask for More Playtime" from a reminder and the parent approves or declines (EVD-500) | One-off, human-in-the-loop. No documented bounded amount, no documented daily cap on top-ups → **an adult can top up unlimited times**; there is no ledger. |
| **Offline scope** | "Play time restrictions for offline child profiles apply only to the PS4 system where they were set. Play time restrictions for online [SEN] accounts … apply … no matter which PS4 system they log into" (EVD-503) | Device-local enforcement for offline profiles; roaming enforcement for online accounts. Whether a PS5 enforces a remote edit while offline is **not documented** → `UNKNOWN`. |
| **Public API** | — | **No public API.** Sony publishes no PSN family, playtime or parental-controls API (EVD-513, EVD-514). PSN wrappers are `UNOFFICIAL` (§7). |
| **Usage stats** | Parent sees playtime in the Family app / web family page; child sees playtime on console | Human-readable only. No export. |

### 2.2 Xbox (Xbox One, Xbox Series X|S)

| Mechanism | What it is | Can / cannot |
|---|---|---|
| **Microsoft Family Safety screen time** | Per-platform (Windows / **Xbox** / Mobile) schedules: "use a different schedule daily or the same one all week", set time ranges **and** total hours per day, apply to other days or "Every day" (EVD-501) | Strongest model of the three: per-day windows *and* per-day quotas, remotely editable. |
| **Per-app / per-game limits** | "Apps, features, and games" → turn on *App and game limits*, pick an app or game, set daily amount and allowed hours, "same limits every day or tailor a schedule for each day of the week" (EVD-502) | Documented as extending to Xbox. This is the only console path to a **separate YouTube/Netflix budget**. |
| **Remote edit surfaces** | `account.microsoft.com/family` (web) and the Family Safety app (EVD-501, EVD-502) | Fully remote; the console is only the enforcement point. |
| **Extra time** | "adjust as you go by allowing more time"; turn limits off temporarily (EVD-501) | Manual, unbounded, no ledger. |
| **Sign-in accounting** | "Remind family members to sign out if they are not actively using their XBOX console – **screen time counts as long as they are signed in**" (EVD-501) | Usage = signed-in wall-clock, not gameplay. A child left signed in burns budget while watching TV. |
| **Public API** | Microsoft Graph exposes no Family Safety/screen-time resource; Family Safety team: "currently there is no public API for Family Safety" (EVD-504) | **No public API.** |
| **Usage stats** | Per-device "today's screen time" in app/web; per-app usage | Human-readable only. |

### 2.3 Nintendo (Switch, Switch 2)

| Mechanism | What it is | Can / cannot |
|---|---|---|
| **Scope** | "**Parental Controls are set for the console, not each individual user.** The same restrictions will apply to everyone who uses the console" (EVD-505) | Fatal for per-child accounting on a shared console. Both children share one budget, or each child needs their own console. |
| **Play Time Limit** | Daily limit "scroll from none up to 6 hours", toggle **Set Days Individually** for per-day-of-week values; *Bedtime* window; console uses whichever comes first (EVD-505) | Per-day schedule and bedtime. Max 6 h/day. |
| **Remote edit** | Nintendo Switch Parental Controls app on a smart device; linking the console is required; settings can be shared to a second guardian's device (EVD-505) | Remote from phone only — **no web console for parental controls**. |
| **Extra time** | "extend today's play time limit by 5, 15 or 30 minutes at a time, or turn it off for the day" (EVD-505) | Manual, in fixed increments, no ledger. |
| **Per-title control** | Restricted Software by age rating; "individually selected games that any selected settings don't apply to" (EVD-505) | Whitelist/blacklist by title, not a per-app time budget. |
| **Public API** | — | **No public API** for the parental controls app or for play activity (EVD-514). |
| **Usage stats** | Play activity in app, weekly/monthly summary | Human-readable only. |

---

## 3. Requirement answers

| REQ | Answer | Status |
|---|---|---|
| **REQ-052** Console: restrict play time per child | Enforceable on PS4/PS5 and Xbox per child account; **not** per child on Nintendo (console-wide). All three are manual-first-party, none automatable. | `PARTIAL` |
| **REQ-006** Shared device session-owner | PlayStation and Xbox resolve identity by signed-in account. Nintendo has one policy for the whole console — no session owner. | `PARTIAL` |
| **REQ-003** Device bound to a child | Console hardware cannot be bound to a child; the *account* is. A child signing into another console carries their PSN/Xbox limits with them. | `PARTIAL` |
| **REQ-063** Guest/adult switching | Handled by PIN/passkey on Xbox and by console-wide policy on Nintendo; on PlayStation an unprotected adult profile on the same console is a direct bypass. | `CONDITIONAL` |
| **REQ-064** Input switching | Not applicable to consoles (no external inputs); the analogous hole is *profile* switching. | n/a |
| REQ-051 (TV/console automation) | Automation is only possible via `UNOFFICIAL` private APIs; treat as manual flow with parent approval. | `UNOFFICIAL` |

---

## 4. Time-limit mechanics, precisely

- **Granularity:** Sony and Microsoft both support per-day-of-week *duration* plus *allowed windows*.
  Nintendo supports per-day duration plus one bedtime window, capped at 6 h.
- **Expiry behaviour:** Sony can either notify only or **Log Out** the child (EVD-500). Microsoft ends
  the session at the quota. Nintendo suspends the software (EVD-505). Only Sony's "Log Out" gives a
  hard stop; "Notify Only" is advisory and should not be treated as enforcement.
- **Remote top-up is real but unbounded:** all three permit repeated manual extensions with no
  documented ceiling and no audit trail exportable to a parent. A wallet cannot *meter* it; it can
  only prompt a human.
- **Concurrency:** Sony's per-day budget is shared across PS4 and PS5 for the same child (EVD-500).
  Nintendo's is per console. Microsoft's is per device by default, so two Xbox consoles can each
  consume a full quota → `UNKNOWN` whether a family-wide cap exists.

---

## 5. Platform / edition / region branches

| Branch | Consequence |
|---|---|
| **PS4 vs PS5** | Same Family Management model, but remote "Change Playtime for Today" is documented for the PlayStation Family app and PS5 only (EVD-500). PS4-only households keep web editing but may lack in-session top-up. |
| **Xbox One vs Series** | Same Family Safety model. Offline behaviour differs by OS generation and is `UNKNOWN`. |
| **Switch vs Switch 2** | Switch 2 moved parental controls partly on-console and added GameChat controls (EVD-505). Both remain **console-wide**, not per user. |
| **Region = Russia (assumed)** | PSN account/store availability, Microsoft Store/Xbox purchasing and Nintendo eShop/NSO access in Russia have been restricted since 2022. **Family-management surfaces may remain reachable while store/purchase surfaces do not** — this is the single largest open question and is `UNKNOWN` here (no verification performed). If the household uses accounts registered to another region, limits, time zone and currency behaviour follow that region. |
| **Account age/region mismatch** | A child account's date of birth drives default safety settings and, in Microsoft's case, default screen-time presets. Wrong DOB = wrong defaults. |

---

## 6. PoC specifications

All PoCs are **BLOCKED**: no console hardware, no child accounts, no guardian credentials on the
research workstation. Preconditions stated exactly; nothing below is a result.

| ID | Hypothesis | Link | Device | Status |
|---|---|---|---|---|
| CON-POC-001 | A PS5 per-day playtime schedule set only from the web is enforced on the console within one session. | REQ-052, REQ-003 | PS5 (any model, current firmware) | `BLOCKED` |
| CON-POC-002 | Repeated remote "Change Playtime for Today" can be driven by an external scheduler to approximate a metered top-up. | REQ-052 | PS5 + PlayStation Family app | `BLOCKED` |
| CON-POC-003 | Xbox Family Safety per-day quota and per-app limit are enforced, and per-app limits cover YouTube/Netflix. | REQ-052, REQ-063 | Xbox Series X\|S, current OS | `BLOCKED` |
| CON-POC-004 | Xbox screen time stops enforcing when the console is offline, and usage is mis-attributed while signed in idle. | REQ-052 | Xbox Series X\|S | `BLOCKED` |
| CON-POC-005 | Switch 2 console-wide limit cannot separate two children, and 15-min remote extensions are rate-unlimited. | REQ-052, REQ-006 | Switch 2 | `BLOCKED` |
| CON-POC-006 | A child can reach an unprotected adult profile or guest on PS5/Xbox and escape all limits. | REQ-063 | PS5, Xbox Series | `BLOCKED` |

### CON-POC-001 — PS5 remote schedule enforcement
- **Preconditions:** PS5 on current firmware, family manager adult account, one child account with
  DOB set and **time zone set** (mandatory, EVD-500), child signed in on the console, web access to
  `playstation.com/acct/family`.
- **Procedure:** (1) From web only, set Restrict=Restrict, When Playtime Ends=Log Out, duration 30 min
  for today. (2) Start a game on the console without touching console settings. (3) Observe at 30 min.
  (4) Repeat with the console offline after the edit.
- **Expected:** logout at 30 min when online; offline result `UNKNOWN`.
- **Pass:** limit applied without any console-side action. **Fail:** limit needs console re-save, or
  is ignored until next boot.
- **Negative scenarios:** child changes console time zone; child disables network mid-session;
  child plays a disc game (same account, so same limit — verify).

### CON-POC-002 — Remote top-up as a metered control
- **Preconditions:** as CON-POC-001, plus a script or human with app access and a stopwatch.
- **Procedure:** request "Change Playtime for Today" 5× in one hour; log latency, whether the amount
  is bounded, whether the child sees each grant, and whether the parent surface rate-limits.
- **Expected:** each grant is immediate and unbounded; no API, no audit export.
- **Pass (for automation):** a documented, idempotent, rate-safe mechanism exists → it does not.
  **Fail:** manual-only, unbounded → the wallet cannot enforce, only prompt.
- **Impact:** confirms console spend must be modelled as *parent-approved discretionary grants*, not
  as an automatic debit from a balance.

### CON-POC-003 — Xbox per-day + per-app
- **Preconditions:** Xbox Series console, adult organizer in a Microsoft family group, child Microsoft
  account added and console connected to the group, Family Safety app + `account.microsoft.com/family`.
- **Procedure:** set Xbox quota 45 min for Tuesday only; add a separate 20-min limit on YouTube;
  play YouTube then a game; observe stop points; check the reported "today's screen time".
- **Expected:** both limits enforced; per-app limit visible for Xbox apps.
- **Fail modes:** app not listed for the Xbox platform tab; per-app limit applies only to Windows.
- **Impact:** if it passes, Xbox is the only console where entertainment apps have a separate budget.

### CON-POC-004 — Offline and idle accounting
- **Preconditions:** as CON-POC-003, console able to lose network (airplane mode / Wi-Fi off).
- **Procedure:** (a) exhaust 20 of 45 min, disconnect, keep playing, observe; (b) leave the child
  signed in idle for 30 min and check burn-down.
- **Expected (documented hint):** screen time counts while signed in (EVD-501); offline enforcement
  `UNKNOWN`, field reports say it lapses.
- **Impact:** decides whether "internet-off is not game-time control" applies to consoles as well.

### CON-POC-005 — Switch 2 shared-console accounting
- **Preconditions:** Switch 2, Nintendo Account family group, Parental Controls app linked, both
  children as users on the same console.
- **Procedure:** set 60 min/day with "Set Days Individually"; child A plays 60 min; child B attempts to
  play; then extend today by 15 min twice.
- **Expected:** B is blocked (shared budget); extensions apply console-wide.
- **Impact:** if confirmed, Nintendo is excluded from per-child requirement regardless of API.

### CON-POC-006 — Profile escape
- **Preconditions:** PS5 and Xbox Series with one adult profile and one child profile; adult profile
  without PIN/passkey.
- **Procedure:** child signs out, selects adult profile, plays 30 min; repeat with guest.
- **Expected:** no restriction applies on the adult profile.
- **Impact:** any console design must include profile-level lock (PIN) as a hard prerequisite.

---

## 7. Unofficial integrations (not recommended; risk stated)

| Project | Surface | Auth | Risk |
|---|---|---|---|
| `psn-api` / `psnawp` / PS-family scrapers | Private PSN web endpoints (same as PlayStation app) | **NPSSO token** scraped from a logged-in browser session; long-lived, effectively a session credential | `UNOFFICIAL`. Token in a config/DB is a full-account credential. Sony has changed endpoints repeatedly; no SLA; ToS prohibits automated access → account suspension risk. Cannot set playtime limits. |
| `xbox-webapi-python`, HA Xbox integration | Xbox Live private endpoints | OAuth via Microsoft account, refresh token stored locally | `UNOFFICIAL`. Gives presence/title/playtime for the *signed-in* account, not family screen-time policy. Token theft = account takeover. |
| `nxapi` | Nintendo Switch Online private API | Nintendo Account session token (mobile app impersonation) | `UNOFFICIAL`. Play activity only; parental controls are not exposed. High breakage rate after NSO app updates. |
| `ms-family-safety` (ludufre), `HAFamilySafety` | `mobileaggregator.family.microsoft.com` private mobile API | OAuth bearer + long-lived refresh token | `UNOFFICIAL` **and contrary to an explicit vendor statement** that no public Family Safety API exists (EVD-504). This is the only path that appears to expose screen-time schedules *and* approve bonus time — precisely the capability the product needs, which makes the temptation high and the ban/compliance risk material. |

No unofficial path is recommended. Each requires storing a credential that is equivalent to the
parent's account, none has a documented stability or rate contract, and all break the vendor ToS.

---

## 8. Bypass and failure modes

1. **Unprotected adult profile on the same console** — switch profile, all limits gone (CON-POC-006).
2. **Guest / "play without signing in"** where the platform allows it — unaccounted usage.
3. **Console offline** — Xbox and Sony enforcement offline is at best device-local and `UNKNOWN`;
   field reports of limits lapsing offline are common. *Internet-off is not game-time control.*
4. **Clock/time-zone manipulation** — Sony requires a per-child time zone and the child can change
   console time zone if not locked; Nintendo bedtime depends on system clock.
5. **Signed-in idle burn** — Xbox counts wall-clock while signed in (EVD-501), so a child loses budget
   without playing, then disputes the ledger.
6. **Second console / second account** — Nintendo budget is per console; Microsoft quota is per device.
7. **Disc games** — enforcement is account-level, so a disc game should be limited identically; this is
   `UNKNOWN` on PS5 offline and must be tested.
8. **Power-off / unplug** — **not a control**. It ends the session but teaches nothing, is trivially
   repeated, and produces no usage record. Explicitly excluded from the design space.
9. **Account-region hopping** — a child account in another region may take different family defaults.
10. **Factory reset** — restores an unmanaged console; requires physical access control, outside software scope.

---

## 9. Evidence register

| ID | Source (title) | URL | Section / symbol | Supports | Limitations |
|---|---|---|---|---|---|
| EVD-500 | PlayStation Support — "How to set playtime on PlayStation" | https://www.playstation.com/en-us/support/account/play-time-controls-playstation/ | "How does playtime work?"; "Duration and Playable Hours" | Per-day schedules, remote edit, Change Playtime for Today, Ask for More Playtime, PS4+PS5 shared | Marketing-adjacent support page; no API statement |
| EVD-501 | Microsoft Support — "Set screen time limits across devices" | https://support.microsoft.com/en-us/family-safety/set-screen-time-limits-across-devices | Steps, tips | Per-day schedule, web+app editing, "counts as long as signed in" | Does not state offline behaviour |
| EVD-502 | Microsoft Support — "Set app and game limits" | https://support.microsoft.com/en-us/family-safety/set-app-and-game-limits | "Apps, features, and games" | Per-app limits across Windows/XBOX/Android, per-day-of-week | Does not enumerate which Xbox apps are limitable |
| EVD-503 | PlayStation Support US — "PS4: Play Time Management for Child Accounts" | https://support.us.playstation.com/articles/en_US/KC_Article/PS4-Play-Time-Management-for-Child-Accounts | "Play Time Setting Options" | Offline profile limits are device-local; online account limits roam; web editing | PS4-specific; undated article |
| EVD-504 | Microsoft Q&A — "Is there a Family Safety API?" | https://learn.microsoft.com/en-us/answers/questions/2647528/is-there-a-family-safety-api | Answer by Family Safety developer | "currently there is no public API for Family Safety" | Forum answer, not a docs page; dated by access |
| EVD-505 | Nintendo Support — "How to Set Up, Adjust, or Remove Parental Controls on Nintendo Switch 2" | https://www.nintendo.com/en-gb/Support/Parental-Controls/How-to-Set-Up-Adjust-or-Remove-Parental-Controls-on-Nintendo-Switch-2-2843839.html | Note; "Play Time Limit"; "Bedtime" | Console-wide scope, 6 h cap, Set Days Individually, +5/15/30 min extensions, per-title restrictions | Switch 2 only; Switch 1 wording differs |
| EVD-506 | Nintendo (ESRB parental-controls listing) — Switch 2 | https://esrb.org/tools-for-parents/parental-controls/nintendo-switch-2 | "Vary By Day" | Corroborates per-day-of-week limits via app | Third-party summary |
| EVD-507 | PlayStation Blog — "How to set your family's PS4 play time using 5.50's Play Time Management" | https://blog.playstation.com/archive/2018/03/09/how-to-set-your-familys-ps4-play-time-using-5-50s-play-time-management | — | Web/PS App availability of playtime management | 2018; product-positioning evidence only |
| EVD-508 | Gladys Assistant — PSN integration | https://gladysassistant.com/docs/integrations/external/playstation-network | Intro | "Sony offers no public API"; NPSSO auth `UNOFFICIAL` | Third-party integration doc |
| EVD-509 | dev.to — multi-platform game library app | https://dev.to/hexguardsec/i-built-a-self-hosted-app-to-see-all-my-steam-playstation-and-xbox-games-in-one-place-81l | Body | PlayStation has no public API; NPSSO-based scraping, breakage risk | Blog post, anecdotal |
| EVD-510 | GitHub — `ludufre/ms-family-safety` | https://github.com/ludufre/ms-family-safety | `docs/library.md`, `docs/cli.md` | Private Family Safety mobile API: roster, devices, day screen time, `approve-request` bonus time | `UNOFFICIAL`; GitHub page blocked to extractor (403); snippet-only evidence, not executed |
| EVD-511 | GitHub — `noiwid/HAFamilySafety` | https://github.com/noiwid/HAFamilySafety | README capability table | Base URL `mobileaggregator.family.microsoft.com`, OAuth bearer + refresh token, covers Xbox screen time, device lock, bonus time | `UNOFFICIAL`; 403 on extract; maintenance unverified |
| EVD-512 | GitHub — `MichelleFindlay/XP-Ledger` | https://github.com/MichelleFindlay/XP-Ledger | Platform table | Nintendo "has none" (no public API); PSN needs NPSSO | Anecdotal third-party claim |
| EVD-513 | Microsoft Q&A — Xbox screen-time bypass report | https://learn.microsoft.com/en-us/answers/questions/2762943/son-found-a-way-to-bypass-xbox-screen-time-restric | Question body | Offline + clock manipulation bypass reported by parent | User report, `UNOFFICIAL`, unverified |
| EVD-514 | Reddit r/XboxSupport — offline play with screen time limits | https://reddit.com/r/XboxSupport/comments/1w5rz4t/is_there_a_way_to_allow_playing_on_an_xbox_with | Thread | Limits block play when offline; offline behaviour undocumented | Anecdotal |
| EVD-515 | Screenwise guide — Xbox One offline play | https://screenwiseapp.com/guides/the-ultimate-guide-to-xbox-one-offline-play | Parental controls section | Disc games work offline; parental settings need online configuration first | Third-party guide, not vendor |
| EVD-516 | Internet Matters — PS5 parental controls | https://internetmatters.org/parental-controls/gaming-consoles/playstation-5-ps5 | "Limit screen time" | Family settings managed at `playstation.com/acct/family` | NGO summary |
| EVD-517 | Nintendo — "How to Set Play-Time Limits" (parents) | https://www.nintendo.com/sg/parents/switch/time/settings.html | Steps | Play Time Limit adjustable from the parental controls app | Switch 1-era page |
| EVD-518 | IGN — Nintendo Switch 2 parental controls guide | https://ign.com/wikis/nintendo-switch-2/How_to_Set_Up_Parental_Controls | "Play Time Limit" | Daily limit resets at midnight; per-day option; bedtime | Third-party |
| EVD-519 | TheGamer — Switch 2 parental controls | https://thegamer.com/nintendo-switch-2-how-to-set-up-parental-controls | Body | Per-day-of-week fine tuning | Third-party |
| EVD-520 | Microsoft Support — family safety default settings (Q&A) | https://learn.microsoft.com/en-ca/answers/questions/5307422/what-are-the-family-safety-default-settings-can-fa | Answer | Defaults depend on child's age; under-8 preset | Community answer |
| EVD-521 | Microsoft Support — "Screen time information is not shared with you" | https://support.microsoft.com/en-us/family-safety/set-screen-time-limits-across-devices | Same page, that section | Organizer role required to view a child's screen time | — |
| EVD-522 | Safemama — Xbox parental controls guide | https://safemama.com/xbox-parental-controls | Body | Screen time set in app/web, "not on the console" | Third-party |

---

## 10. Limitations / UNKNOWNs

- **Offline enforcement is the decisive unknown** and is documented nowhere by any vendor for the
  exact case "schedule edited remotely, console then offline". Field reports conflict.
- **Regional availability in Russia** was not verified. Whether PSN family pages, Microsoft Family
  Safety and the Nintendo parental controls app/linking are reachable and functional in Russia is
  `UNKNOWN`; this could invalidate every remote-management claim for the household.
- **PS5 app-level restriction** of streaming apps (YouTube/Netflix) is not documented as a per-app
  time budget; only age-level restriction exists. Mark `UNKNOWN`, not "no".
- **Nintendo Switch 1 vs 2** differ; only Switch 2 was read in depth here.
- **Usage stats are never machine-readable.** Every "export" claim found was a community scraper.
- **No vendor states a maximum number of top-ups per day**; absence of a documented limit is not
  proof of no limit.
- Console and firmware versions were not pinned (no hardware).

---

## 11. Implications for build / buy / integrate

1. **Do not design a console connector.** There is no supported API on any platform; the only
   automatable path is a private Microsoft Family Safety endpoint that the vendor explicitly says does
   not exist publicly. Building on it would put the parent's primary account at risk of suspension.
2. **Model consoles as "manual, parent-approved" spend.** The wallet holds the intent ("child has
   30 min left today"); the product notifies the parent with a one-tap deep link into the vendor app;
   the parent performs the top-up; the child's ledger is reconciled by the parent or left advisory.
3. **Xbox is the best-value manual target** (per-day quotas, per-app limits incl. YouTube/Netflix, web
   editing). PlayStation is second (per-day + hard logout). Nintendo is **out of scope for per-child**
   because its policy is console-wide.
4. **Require profile lock as a design precondition** on PlayStation and Xbox; without it every limit
   is one profile-switch away.
5. **Never count power-off, unplugging or internet-off as control.** They are bypasses, not levers.

---

## 12. What would change this verdict

- A vendor publishing a family/parental-controls API or a documented OAuth scope for Family Safety —
  would flip Q5 on that platform from `UNSUPPORTED` to `DOCUMENTED`.
- A real-device run showing remote-edited limits enforced while offline — would remove the largest
  bypass and make consoles credible for supervised use.
- Confirmation that the household's Russian accounts can use Family Safety / Parental Controls at all
  — if not, consoles drop to "what the console itself can do offline", i.e. near-zero.
- Evidence that Nintendo Switch 2 can hold two independent child budgets — would restore Nintendo to
  the per-child comparison.
