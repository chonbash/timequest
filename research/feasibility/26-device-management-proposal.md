# 26 — Device Management Integration Proposal (версия 2, исправленная)

**Дата:** 2026-11-30
**Основание:** 24-native-api-matrix.md, 25-oss-reuse-matrix.md, PoC в `research/poc/`
**Статус:** предложение по интеграции; платформенные PoC не завершены (Windows — прогон 1, iOS — сборка
без устройства). Phase 0 закрыта решением владельца: **CONDITIONAL GO** (`22-feasibility-decision.md`).

## 0. Что исправлено по сравнению с версией 1

| FND | Ошибка версии 1 | Исправление |
|---|---|---|
| FND-001 | MDM считался основным путём iOS | **Основной путь — FamilyControls + ManagedSettings + DeviceActivity без MDM, supervision, ABM и без стирания.** MDM — только резерв |
| FND-002 | Один PoC смешивал блокировку профилем и снятие через `ManagedSettingsStore` | Два независимых PoC: IOS-POC-010 (Screen Time, приоритет) и IOS-POC-011 (MDM: `InstallProfile` → `RemoveProfile` → `InstallProfile`) |
| FND-003 | «AppLocker только Pro/Enterprise/Education» | С KB5024351 редакция не требуется: Win10 2004+ и Win11 применяют политику на всех редакциях. Отдельно — требование **MDM-регистрации** (Pro+), если выбран MDM-путь |
| FND-004 | «macOS supervision только через ABM» | macOS 11+ supervised при Device Enrollment **без ABM**; неудаляемость профиля — отдельное свойство ADE |
| FND-005 | `Set-AppLockerPolicy -Merge` как универсальное снятие; глобальный `AuditOnly` | Точечное правило с детерминированным GUID, read-modify-write, адресация по `UserOrGroupSid` |
| FND-006 | webOS исключён из-за отсутствия MDM | Не исключается: проверяются активное приложение, закрытие, удержание, продление devmode, связка с сетью |

## 1. Разделение слоёв

| Слой | Что закрывает | Где обязателен |
|---|---|---|
| FamilyControls / Screen Time API | OP-03 (щит), OP-05 (перекрытие при запуске), OP-07 (локальный учёт), OP-09 (локальное истечение) | iOS — основной путь; нативной macOS-версии нет |
| MDM / конфигурационный профиль | OP-01, 02, 08, 10, 11, 12, 14; OP-13 через supervised-профиль | iOS — резерв; macOS — для supervision |
| AppLocker (локальная политика) | OP-03, 04, 08, 10, 11, 14 | Windows |
| Собственный агент | OP-05, 07, 09, health | Windows; macOS (наблюдение/закрытие) |
| Control plane | баланс, лизинг, образование, аудит | Все платформы |

Один объект не должен управляться одновременно профилем MDM и таймером: профиль не умеет истекать, а снять
его из приложения нельзя (это и была ошибка FND-002).

## 2. iOS — основной путь FamilyControls (без MDM)

**Механизм:** приложение с расширениями `DeviceActivityMonitor`/`ShieldConfiguration`, авторизация
`AuthorizationCenter.requestAuthorization(for: .child)`.

**Почему этого может хватить:** Apple документирует, что авторизация приложения родителем запрещает
ребёнку удалять это приложение и выходить из iCloud, пока оно авторизовано. Анти-удаление — свойство
семейной авторизации, а не MDM.

**IOS-POC-010** (`research/poc/ios/TimeQuestProbe/`, код написан, собирается без подписи):

| Сценарий | Последовательность | Ожидание |
|---|---|---|
| A — Block | `FamilyActivityPicker` → `ManagedSettingsStore.shield.applications = tokens` | выбранное приложение под щитом, остальные работают |
| B — Grant | `store.shield.applications = nil` | приложение снова открывается |
| C — Expire | `DeviceActivitySchedule` (≥15 мин) + `intervalDidEnd` → повторно поставить щит | щит возвращается без запуска приложения; задержка измеряется |

Ограничения, которые PoC измеряет, а не предполагает:
1. Минимальный интервал `DeviceActivitySchedule`: Apple документирует ошибку `intervalTooShort` и называет
   минимум 15 минут; кнопка «Проверить минимальный интервал» (300/600/900/1200/1800 с) подтверждает это
   на конкретной версии iOS.
2. Задержка `intervalDidEnd` при спящем телефоне.
3. Поведение после перезагрузки и в авиарежиме.
4. Сохраняется ли щит, если приложение не запускалось после истечения.

**Резерв — IOS-POC-011**, только при провале 010: supervised iPhone (Apple Configurator **стирает
устройство**) + NanoMDM + профиль `com.apple.applicationaccess` с `blockedAppBundleIDs`.
Сценарий: `InstallProfile` → `RemoveProfile` → `InstallProfile`.

**Разделение entitlement:**
- **Development** — `Family Controls (Development)`: сборки из Xcode на зарегистрированном устройстве, отладка;
  распространения не даёт.
- **Distribution** — `Family Controls (Distribution)`: запрашивается Account Holder отдельно на каждое
  приложение **и каждое расширение**; нужен для TestFlight, Ad Hoc, App Store.

## 3. Windows — AppLocker + агент (без MDM)

**Почему без MDM:** MDM-регистрация требует Pro+ и сервера; AppLocker применяет политику локально и, с
KB5024351, на любой редакции.

**WIN-POC-010** (`research/poc/windows/applocker/`):
- `TimeQuestAppLocker.ps1`: `Apply` / `Remove` / `Status` / `Backup` / `Restore` для одного правила.
- Правило адресуется парой (`ExePath`, `UserSid`), GUID детерминирован → повторный `Apply` обновляет правило.
- **`Apply` ставит вместе с Deny Allow-базу** (`Path="*"` в Exe и «подписанные пакетные приложения» в Appx):
  AppLocker — allowlist с implicit deny, одно Deny-правило в пустой коллекции блокирует всё для всех
  (см. `21-independent-review.md` §2.2).
- `Remove` удаляет только свои узлы; сторонние правила остаются.
- `EnforcementMode` коллекции не переключается (глобальный `AuditOnly` запрещён).
- `Backup`/`Restore` — обязательный откат после эксперимента.
- Уже запущенное приложение закрывает `Invoke-TimeQuestExpiry.ps1` (SYSTEM: Deny + предупреждение +
  graceful/terminate по SID владельца), а не AppLocker.

**Что измеряется:** применение на Windows **Home**; поведение уже запущенного приложения; возврат запрета по
таймеру (`Set-TimeQuestExpiry.ps1`); сохранение после перезагрузки/офлайна; неизменность чужих правил.

## 4. macOS — граница возможностей текущей ОС

**Доступно сейчас (macOS 26.x):**
1. **Screen Time** — App Limits, Downtime, Always Allowed, пароль; управление с другого устройства через
   Family Sharing. Только вручную, API нет.
2. **MDM-профили ограничений** (`com.apple.applicationaccess`) — запрет установки/удаления приложений и
   ограничения контента; **блокировки конкретного приложения нет** (`blockedAppBundleIDs` — macOS `n/a`,
   `com.apple.app.lock` — iOS/tvOS).
3. **Supervision без ABM** — macOS 11+ при Device Enrollment; enrollment-профиль снимается **администратором**
   (неудаляемость — только ADE/ABM).
4. **Веб-фильтрация** — `com.apple.webcontent-filter`.

**Появится в macOS 27:** `com.apple.configuration.app.settings` с `DeniedBinaries` (`PathPrefix`/`TeamID`/
`SigningID`/`CDHash`) — блокировка запуска. Это будущий механизм, а не единственная возможность платформы.

**Следствие:** на текущей ОС macOS автоматизируется только собственным агентом (наблюдение + закрытие), а не
системной блокировкой. MAC-POC-009 проверяет enrollment/supervision сейчас, `DeniedBinaries` — после
обновления; тестовое приложение должно быть **реально установленным**.

## 5. webOS — не исключается

Проверяются пять операций (WEBOS-POC-001): активное приложение (`getForegroundAppInfo`), закрытие
(`close` / `dev/closeByAppId`), удержание (цикл «закрыть снова»), продление Developer Mode, связка с сетевым
ограничением. При подтверждении W-1/W-2 webOS переходит в «мягкий контроль + подтверждение родителя»; иначе
остаётся ручным. Root и модификация прошивки не используются.

## 6. Android и консоли

Без изменений: Android требует device owner (factory reset) и в парке отсутствует; консоли — только
вендорские семейные настройки, API нет.

## 7. Минимальный объём собственной разработки

| Платформа | Работа | Оценка |
|---|---|---|
| iOS | приложение + 2 расширения (PoC написан и собирается) | 5–10 дней до MVP |
| Windows | служба + правила + таймер + health + откат | 8–15 дней |
| macOS | агент наблюдения/закрытия | 5–8 дней |
| webOS | внешний цикл «опрос + закрытие» | 2–4 дня при подтверждении W-1/W-2 |
| Сервер | политика, лизинг, аудит | 5–10 дней |

## 8. Блокеры

1. iPhone ребёнка + Apple Developer Program (для Family Controls даже в разработке).
2. Windows VM (VMware Fusion установлен локально — можно поднять без покупок).
3. macOS 27 для `DeniedBinaries`; для части A — согласие на enrollment-профиль.
4. Телевизор: модель, webOS, Developer Mode, IP.

## 9. PoC и инструкции

| PoC | Файл |
|---|---|
| IOS-POC-010 | `research/poc/ios/TimeQuestProbe/README.md` |
| IOS-POC-011 (резерв) | раздел 2 этого документа + 24-native-api-matrix |
| WIN-POC-010 | `research/poc/windows/applocker/README.md` |
| MAC-POC-009 | `research/poc/macos/README.md` |
| WEBOS-POC-001 | `research/poc/smart-tv/README.md` |
| Порядок запуска | `research/poc/RUNBOOK.md` |
