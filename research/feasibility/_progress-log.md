# Progress Log — Phase 0

Append-only. Newest entries at the bottom. Every entry states what was actually run or read, so that
nothing in this study rests on "it was discussed".

## 2026-11-30 — Session 1

**Environment recon (executed).**
- macOS 26.5.1 arm64, Xcode 26.6, Swift 6.3.3, Node 26.11.1, pnpm 12.4.2, Python 3.9.6, uv 0.12.17,
  Docker 29.9.3 / Compose v5.7.1.
- 0 valid code-signing identities; no connected iPhone; no simulator runtime listed; no Windows, TV
  or console hardware attached.
- Outbound HTTPS works: developer.apple.com 200, learn.microsoft.com 200, github.com 200.
- BMAD 6.12.4 installed (modules `core`, `bmm`); `_bmad` installer-managed.

**Gate 0 artefacts produced.**
- README, 00-research-plan, 01-project-context, 02-open-questions (OQ-001…035),
  03-requirements-catalog (REQ-001…090), 17-hypothesis-register (HYP-001…032),
  18-poc-register, `_research-brief.md` with EVD ranges and independence rules.

**Priority corrections recorded before research (anti-rationalisation).**
- HYP-004 (server-initiated policy without app launch) downgraded: the target scenario allows a
  child-initiated activation, so silent push is not a P0 blocker; remote *revocation* still matters.
- HYP-015 (network as primary enforcement) rejected as P0; tested as secondary/defence-in-depth.

**Logic PoCs executed (LOGIC-ONLY, no platform claims).**
- `research/poc/time-management/run_time_pocs.py` → 18/18 cases pass. Covers TIME-POC-001…005 and
  SEC-POC-002: concurrency, double-spend, refund-once, daily cap, clock rollback/jump/frozen,
  offline bound, reboot+rollback, revocation, concurrency limit, lease binding, outage, 200 random
  clock-walk trials, receipt replay/forgery.
- Model bugs found and fixed by running it (this is why it was written): refund was posted as
  `total - used` on top of an already-debited reservation (double debit), the daily cap ignored
  held reservations, and lease TTL was conflated with the offline check-in window.
- `research/poc/education/run_edu_pocs.py` → 13/13 cases pass. Covers EDU-POC-001 (exact rational
  arithmetic, algebraic equivalence by sampling, closed answers, grammar gaps, hostile payloads),
  EDU-POC-002 (adaptive difficulty, easy-item farming), EDU-POC-004 (injection cannot reach the
  ledger, receipt forgery/replay rejected, one item pays once, residual per-item risk measured).
- Results: `poc-results/time-poc-results.json`, `poc-results/edu-poc-results.json`.

**Platform PoCs.** All remain BLOCKED — missing hardware, signing identity, entitlement, or device
access. No fabricated results were produced.

**Desk research dispatched (parallel, independent).** Workstreams A market, B iOS, C Windows,
D macOS, E Smart TV. Second wave (F consoles, G network, H time synthesis, I education, J security,
K deployment, independent reviewer) follows after the first reports land.

**Open owner decisions outstanding.** OQ-001…008 and OQ-019/020/025/026/027 block the decision, not
the research. See 02-open-questions.md.

## 2026-11-30 — Lead cross-checks (independent of subagent reports)

Verification is done by fetching the source and reading the exact string, not by trusting the report.

| Check | Source fetched | Verified wording | Effect |
|---|---|---|---|
| Family Controls availability | `developer.apple.com/tutorials/data/documentation/familycontrols.json` (HTTP 200) | platforms: iOS 15.0, iPadOS 15.0, **Mac Catalyst 15.0**; no macOS, no tvOS | Mac path is Catalyst-only, not a native macOS framework; tvOS has no shielding (confirms EVD-421). Workstream D must not assume native macOS support. |
| Family Controls capability/distribution | `.../documentation/xcode/configuring-family-controls.json` | "This capability is available on iOS and visionOS"; the distribution entitlement "supports provisioning profiles for development, **Ad Hoc**, and App Store distribution" | Ad Hoc family-only distribution is a possible lawful path (CONDITIONAL), not an automatic blocker. `CAP-022` can be CONDITIONAL rather than UNSUPPORTED, pending OQ-007/008. |
| Entitlement request process | `.../documentation/familycontrols/requesting-the-family-controls-entitlement.json` | Account Holder must request permission before distributing; each app and each Screen Time extension target is requested separately | Adds a schedule risk (review turnaround) to the iOS plan; development builds work before approval (secondary: Apple forums). |
| Google TV limits vs Family Link | `support.google.com/families/answer/10491112` | "You can only set these limits on Google TV and can't set them through Family Link" | TV report's central claim is correct; per-child balance cannot be driven by Family Link. |
| Family Safety offline behaviour | Web search only (no official Microsoft statement surfaced) | Secondary sources consistently say the PC applies the **last policy received** and offline devices miss *changes* | Treated as UNKNOWN for enforcement semantics: it supports bounded staleness but does not prove offline persistence or offline non-extension. `WIN-POC-006` is therefore P0, not optional. |

New evidence IDs for lead-verified facts use the reserved range `EVD-1100…EVD-1199` (not used by any workstream).

## 2026-11-30 — Wave 1 reports landed; load-bearing claims re-checked

Reports received: 04 market, 05 iOS mechanics, 05b iOS distribution, 06 Windows mechanics,
06b Family Safety, 08 Smart TV. macOS (07) was rewritten by the lead after two subagent timeouts.

Claims I re-fetched myself, because a mistake in any of them would change the recommendation:

| Claim | My check | Outcome |
|---|---|---|
| Child cannot delete an authorized parental-control app | `developer.apple.com/tutorials/data/documentation/familycontrols.json` | Confirmed verbatim: "authorizing an app prevents the child user from deleting the app that provides parental controls"; and while an authorized app exists the child cannot sign out of iCloud. **HYP-007 moves from OPEN to SUPPORTED (documentary).** |
| Individual (non-child) authorization is removable | `.../authorizationcenter/requestauthorization(for:).json` | Confirmed: the system "removes any restrictions that prevent the user from bypassing parental controls so the user can delete an authorized app". This is why the child-account path matters: a self-installed app on the child's own account has no protection. |
| Microsoft Family Safety has no public API | Report cites MS Q&A; not re-fetched line-by-line | Accepted as DOCUMENTED (secondary, vendor-staff answer). Consequence is conservative: we do not plan on an API. |
| Windows Family Safety **app** is being deprecated | `support.microsoft.com/en-us/servicing/os/windows/docs/2026/11/microsoft-family-safety-app-for-windows-deprecation` | **Confirmed from Microsoft's own page**: announced Nov 2026, deprecation period to late 2027, app removed from Windows in a future version, Store acquisition stops. Not a snippet artifact. |
| Family Controls capability/distribution scope | Xcode DocC JSON | "available on iOS and visionOS"; distribution entitlement supports development, Ad Hoc and App Store provisioning. |
| macOS Family Controls absence | DocC metadata for FamilyControls / ManagedSettings / ManagedSettingsUI / DeviceActivity | All list iOS, iPadOS, Mac Catalyst only. Native macOS absent. `07` written on this basis, with the Catalyst-behaviour question left explicitly UNKNOWN and assigned to MAC-POC-001. |

**Consequence for prioritisation.** The Apple child-account path is now the strongest single
enforcement primitive in the whole fleet (shielding + anti-deletion + anti-iCloud-signout), while the
Microsoft path is weakening (app removal announced). This inverts the naive assumption that Windows
(a "real computer") would be the easiest platform to control.

## 2026-11-30 — Native Device Management Assessment (по запросу владельца)

Прежний вывод «функциональность надо сокращать из-за отсутствия API» проверен заново по системным
интерфейсам, а не по категории Parental Control.

Проверено в первоисточниках (EVD-1202…1249):
- `com.apple.applicationaccess` → `blockedAppBundleIDs`: iOS 15+, **supervised**, macOS `n/a`,
  **deprecated 27.0**; официальный текст — «prevents showing or launching apps».
- `com.apple.configuration.app.settings` (DDM): iOS/macOS/tvOS 27.0, supervised; `DeniedApps` (macOS `n/a`),
  `DeniedBinaries` с `CDHash`/`SigningID`/`TeamID`/`PathPrefix` — **macOS поддерживает** блокировку бинарей.
- Apple Configurator: супервизия вручную без ABM возможна, но **стирает устройство**; профиль,
  установленный на Prepare, пользователь удалить не может.
- MDM-команды: `InstalledApplicationList`, `InstallProfile`, `ProfileList`, `DeclarativeManagement`,
  `RemoveProfile` — OP-02/03/04/08/11/12/14 закрываются; OP-05/07/09 — нет.
- NanoMDM: MIT, активен, поддерживает DM через `-dm` (прокси), сам DDM-сервером не является.
- Microsoft AppLocker CSP: `./Vendor/MSFT/AppLocker/ApplicationLaunchRestrictions/{Grouping}/EXE/Policy`;
  редакции **Pro**, Enterprise, Education, IoT Enterprise, Windows 10 1511+ (не только Enterprise).
  В CSP есть ветка `FamilySafety/{Grouping}` — Microsoft сама использует AppLocker для лимитов.
- Android: `setPackagesSuspended` (device/profile owner) — единственный механизм, ограничивающий уже
  запущенное приложение; требует factory reset + provisioning.
- webOS/Tizen: только Developer Mode, `dev/closeByAppId`, partner-привилегия на kill → непригодно.

Созданы: 24-native-api-matrix.md, 25-oss-reuse-matrix.md, 26-device-management-proposal.md.
Обновлены только изменившиеся выводы: 15 (4 ячейки), 16 (§7), 17 (HYP-003/007/011).

Новые PoC (обоснование: прежний набор не проверял supervised+MDM путь): IOS-POC-010, WIN-POC-010,
MAC-POC-009. Ни один не выполнен — нет устройств/подписи/ABM.

## 2026-11-30 — Исполняемые PoC и исправление FND

**Исправлено:** 26 (переписан, v2), 15 (§9 и 5 ячеек), 17 (HYP-003/005/007/011), 24 (раздел 9),
25 (webOS не исключается), 18 (новые PoC + статусы).

**Локально выполнено (без целевых устройств):**
- iOS: `swiftc -typecheck` обоих таргетов; собран arm64 iOS-бинарник (`LC_BUILD_VERSION platform 2`,
  minos 17.0, sdk 26.5), линкуется с FamilyControls/ManagedSettings/DeviceActivity; `xcodegen` проект
  (2 таргета, 2 схемы, `.appex`-настройки корректны); `plutil -lint` 4/4.
- iOS, блокер среды: `xcodebuild` для устройства требует установленного платформенного компонента
  (SDK есть, runtime нет) — запущена загрузка `xcodebuild -downloadPlatform iOS`.
- Windows: PowerShell 7.7 (portable, без sudo) + стабы AppLocker → `test-harness.ps1` **12/12 PASS**
  (Apply/Re-Apply/Status/Remove/Restore, чужое правило сохраняется, AuditOnly не используется).
- webOS: `bash -n` для трёх скриптов — OK.
- macOS: инструкция + раздел «что можно проверить на 26.x».

**Не выполнено и не выдаётся за выполненное:** ни один платформенный PoC не прогнан на устройстве.

### Дополнение по среде (после фоновых процессов)

- Cask `powershell` в Homebrew недоступен (есть только `powershell@preview`), а установка cask требует sudo
  с паролем. Обход: portable `powershell-7.7.0-osx-arm64.tar.gz` в `~/.hermes/cache/scratch/pwsh` — без sudo;
  харнесс прогнан именно им.
- `xcodebuild -downloadPlatform iOS` продолжает загрузку (SDK 26.5 есть, платформенный runtime нет);
  полноценный `.app`/`.appex` через xcodebuild остаётся заблокированным до её завершения.
- Проверка entitlements через ad-hoc `codesign --entitlements`: подпись ставится, но
  `codesign -d --entitlements` возвращает **пустой словарь** — restricted entitlement
  (`com.apple.developer.family-controls`) не применяется без provisioning profile. Вывод: entitlements
  можно проверить только реальной подписью с профилем; `plutil -lint` подтверждает лишь синтаксис.

## 2026-11-30 — Windows PoC на существующей ВМ (подготовка)

Определено программно: VMware Fusion 26.0.1, vmrun 1.17.0; ВМ `Windows 11 64-bit Arm.vmwarevm`
запущена; гость — **Windows 11 Pro ARM64 build 26200.9974**, 2 vCPU/4 GB, NAT; Tools активны
(`guestInfo.detailed.data` заполнен). ВМ **зашифрована** (`encryptionType=partial`) → vmrun требует
`-vp` для snapshot и любых guest-операций, плюс `-gu/-gp` для команд внутри гостя.

Подготовлено: `collect-os-info.ps1` (только чтение), `run-applocker-tests.ps1` (11 сценариев, фазы
setup/tests/reboot/afterReboot/restore), `run-vm-poc.sh` (оркестратор: snapshot → discover → setup →
tests с порогом `CONSENT_APPLY=YES` → reboot → restore → collect). Синтаксис всех скриптов проверен
(PowerShell 7.7 parser, `bash -n`).

Политика AppLocker не изменялась: без пароля ВМ снимок создать нельзя, а без снимка тесты не запускаются.

## 2026-11-30 — WIN-POC-010, прогон 1 на Windows 11 Pro ARM64 (build 26200)

Реальные результаты (REPORT-run1.md): PASS=9, FAIL=3, INFO=1.

Подтверждено фактическим поведением ОС:
- W0 приложение (копия cmd.exe в ProgramData) запускается под стандартным пользователем — PASS.
- W1 запуск блокируется: «This program is blocked by group policy» — PASS (событие 8004 не поймано, журнал был выключен).
- W3 после Remove приложение снова запускается — PASS.
- W4 планировщик снимает запрет по таймеру — PASS.
- W5 уже запущенный процесс продолжает работать, новый запуск блокируется — PASS (подтверждает ограничение платформы).
- W6 число правил = baseline+1, сторонние не затронуты — PASS.
- W7 запрет действует при отключённой сети — PASS.
- W8 остановка AppIDSvc **не** сняла запрет (blockedBefore=True, launchedWhileStopped=False) — INFO; требует уточнения (служба могла быть перезапущена триггером).
- W11/W11b откат политики и восстановление запуска — PASS.

Дефекты теста (не платформы): W2 — под администратором тоже сработало правило (нужен дамп XML, чтобы отличить дефект SID от поведения платформы); W9 — после reboot AppIDSvc остановлена (Manual/trigger), проверка шла при выключенном AppLocker; W10 — Start-Process без рабочего каталога, недоступного ребёнку.

Исправлено: дамп `effective-policy-after-apply.xml` в результатах, evidence с SID/правилом, запуск службы перед W9, рабочий каталог в W10, включение журналов AppLocker в setup.

## 2026-11-30 — независимое ревью Phase 0 и закрытие фазы

Независимый ревьюер (не участвовал в исследовании) проверил исходники, артефакт прогона 1 и конфигурацию
iOS. Итог — `21-independent-review.md`.

Ключевые находки:
- W1 прогона 1 — ложноположительный: Deny-правило без Allow-базы включает implicit deny и блокирует всё
  для всех. W2 (FAIL) — следствие того же, а не дефект SID. W4 проверял снятие, а не возврат запрета
  (REQ-020 не проверялся). W5 — ограничение платформы, а не выполнение требования. W8/W10 недействительны,
  W9 показал окно обхода после ребута при остановленной службе.
- iOS: пустые entitlements, неверный `NSExtensionPointIdentifier`, перевёрнутая логика аренды (щит ставился
  вместо снятия). Исправлено; сборка без подписи проходит, устройство не запускалось.

Исправлено в коде (без нового агента): Allow-база (Exe `Path="*"` + Appx), W12/W14/W15/W16/W17/W18,
`Invoke-TimeQuestExpiry.ps1` (Deny + предупреждение + graceful/terminate по SID владельца), проверка
состояния службы, дамп источников политики, SHA256 скриптов в отчёте. Проверено стабами: 14/14.

Решение владельца: **Phase 0 закрыта, CONDITIONAL GO** (`22-feasibility-decision.md`). Неполностью
выполненные критерии приняты владельцем и не переклассифицированы; незавершённые эксперименты перенесены
в кандидаты Technical Enablers (`22` §6). Передача в BMAD — `23-bmad-handover.md`. Дальнейшее расширение
feasibility study не выполняется.
