# IOS-POC-010 — FamilyControls без MDM (приоритетный эксперимент)

**Статус:** РАЗРАБОТАН И ПРОВЕРЕН ТИПАМИ (typecheck против iPhoneOS 26.5 SDK). **Не запускался на устройстве.**
**Дата:** 2026-11-30
**Закрывает:** FND-001 (доказать/опровергнуть необходимость MDM), FND-002 (разделить MDM и Screen Time сценарии)

## Что это доказывает

Что семейная авторизация `AuthorizationCenter` + `ManagedSettings` + `DeviceActivity` даёт полный цикл
**Block → Grant → Expire** на iPhone ребёнка **без MDM, supervision, ABM и без стирания устройства**.

Что это **не** доказывает: что MDM не нужен вообще. MDM проверяется отдельно (IOS-POC-011) и только
если FamilyControls не удовлетворит обязательным требованиям.

## Проверено в этой среде (без устройства)

| Проверка | Команда | Результат |
|---|---|---|
| Типы, приложение | `swiftc -typecheck -sdk <iPhoneOS26.5.sdk> -target arm64-apple-ios17.0 Sources/App.swift Sources/SharedProbeSelection.swift` | exit 0 |
| Типы, расширение | то же для `MonitorExtension.swift` | exit 0 |
| Реальная линковка приложения | `xcrun -sdk iphoneos swiftc -emit-executable … -framework SwiftUI -framework FamilyControls -framework ManagedSettings -framework DeviceActivity` | собран Mach-O arm64, `LC_BUILD_VERSION platform 2` (iOS), `minos 17.0`, `sdk 26.5`; линкуется с FamilyControls/ManagedSettings/DeviceActivity |
| Реальная линковка расширения | `swiftc -emit-library …` | собрано (как dylib); `.appex` требует сборки Xcode-проектом |
| Структура проекта | `xcodegen generate` + `xcodebuild -list` | 2 таргета, 2 схемы; у расширения `WRAPPER_EXTENSION=appex`, `APPLICATION_EXTENSION_API_ONLY=YES`, верные `INFOPLIST_FILE` и entitlements |
| plist/entitlements | `plutil -lint` | 4 файла OK |

**Полная сборка (после установки платформы iOS 26.5):**
`xcodebuild … -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build` → **BUILD SUCCEEDED**.
Получен `TimeQuestProbe.app` со встроенным `PlugIns/TimeQuestMonitor.appex`; bundle id:
`com.timequest.probe` и `com.timequest.probe.monitor`; `NSExtensionPointIdentifier` и principal class верны;
оба бинарника — Mach-O arm64. Артефакты: `poc-results/IOS-POC-010/`.

При первой сборке обнаружена и исправлена **реальная ошибка конфигурации**: bundle id расширения не был
префиксован bundle id приложения, из-за чего падала `ValidateEmbeddedBinary` («Embedded binary's bundle
identifier is not prefixed with the parent app's bundle identifier»).

**Запуск в симуляторе iOS 26.5:** приложение установлено и запущено, UI и `FamilyActivityPicker`
отрисовываются (скриншот `poc-results/IOS-POC-010/simulator-ui.png`). Авторизацию `.child` в симуляторе
выдать нельзя — это ограничение платформы, а не PoC.

**Чего среда по-прежнему не даёт:** установку на реальный iPhone (нет устройства и подписи) и проверку
restricted entitlement (`com.apple.developer.family-controls`) — ad-hoc подпись его не применяет.

## Разделение entitlement

| Тип | Что даёт | Что нужно для PoC |
|---|---|---|
| `Family Controls (Development)` | сборка и запуск из Xcode на зарегистрированном устройстве, отладка | **достаточно для IOS-POC-010** |
| `Family Controls (Distribution)` | TestFlight, Ad Hoc, App Store | нужно для эксплуатации, не для PoC |

Запрашивается Account Holder'ом отдельно на приложение **и каждое расширение**; для iOS 26.x при
разработке достаточно Development-варианта, Distribution — перед первой раздачей.

## Блокеры (нужны действия владельца)

1. **iPhone ребёнка** с iOS 17+ и **Apple ID ребёнка в семейной группе** (для `.child`-авторизации нужен
   родитель, подтверждающий запрос).
2. **Apple Developer Program ($99/год).** Возможность `Family Controls` для разработки выдаётся через
   учётную запись разработчика; бесплатный personal team её, как правило, не даёт. Требуется подтвердить
   на практике.
3. **Кабель и Mac** (есть) для установки dev-сборки.
4. **Решение владельца:** разрешить установку тестового приложения на телефон ребёнка (стирание **не**
   требуется — это принципиальное отличие от MDM-пути).

## Сборка

### Вариант A — XcodeGen (рекомендуется)

```bash
cd research/poc/ios/TimeQuestProbe
brew install xcodegen          # если не установлен
export DEVELOPMENT_TEAM=ABCDE12345
./build.sh
```

`build.sh` делает: генерацию проекта → typecheck → `xcodebuild -allowProvisioningUpdates`.
Скрипт намеренно падает, если `DEVELOPMENT_TEAM` не задан, — чтобы не получить «сборка прошла», но без
подписи.

### Вариант B — вручную в Xcode

1. File → New → Project → iOS App, имя `TimeQuestProbe`, интерфейс SwiftUI.
2. Удалить сгенерированный `ContentView.swift`, добавить файлы из `Sources/`.
3. Target → Signing & Capabilities → добавить **Family Controls** и **App Groups**
   (`group.com.timequest.probe`).
4. File → New → Target → **Device Activity Monitor Extension**, имя `TimeQuestMonitor`; заменить
   содержимое на `Sources/MonitorExtension.swift`, добавить те же capabilities и App Group.
5. В `Info.plist` расширения проверить:
   `NSExtensionPointIdentifier = com.apple.deviceactivity.monitor-extension`,
   `NSExtensionPrincipalClass = $(PRODUCT_MODULE_NAME).TimeQuestMonitor`.
   (Без суффикса `-extension` расширение не загружается на устройстве; App Store Connect
   отклоняет такой plist с ITMS-90349.)

## Что исправлено после независимого ревью

| Дефект | Было | Стало |
|---|---|---|
| Логика аренды перевёрнута | «Запустить таймер + щит» ставил щит и в конце снова ставил его | «Выдать время» снимает щит на интервал, `intervalDidEnd` возвращает |
| Расширение отменяло выдачу | `intervalDidStart` ставил щит | `intervalDidStart` снимает щит |
| Нет восстановления, если колбэк не пришёл | — | self-heal при запуске приложения: аренда истекла и мониторинга нет → щит |
| Неверный extension point | `com.apple.deviceactivity.monitor` | `com.apple.deviceactivity.monitor-extension` |
| Пустые entitlements (сборка «проходила» без них) | `<dict/>` в обоих таргетах | `com.apple.developer.family-controls` + App Group; задаются в `project.yml`, чтобы `xcodegen` их не стирал |
| Интервал 120 с в инструкции | недостижим | минимум 15 мин (`DeviceActivityCenter.MonitoringError.intervalTooShort`) |
| Переход через полночь | молчаливое планирование неверного дня | интервал обрезается до 23:59:30 и это пишется в журнал |

Пересборка после исправлений (без подписи): `xcodebuild … CODE_SIGNING_ALLOWED=NO` → **BUILD SUCCEEDED**;
в собранном `TimeQuestMonitor.appex` `NSExtensionPointIdentifier` = `com.apple.deviceactivity.monitor-extension`.
Это проверка конфигурации, а не работы системных ограничений. Артефакт:
`poc-results/IOS-POC-010/build-verification-after-review.txt`.

## Сценарий 2 — Screen Time (приоритет, без MDM)

### Шаги на устройстве

1. Установить приложение на iPhone ребёнка (Xcode, Development-подпись), запустить.
2. **Авторизация:** «Запросить авторизацию (.child)» → родитель подтверждает на своём устройстве.
   Ожидаемо: `approved`. Если `denied` — проверить, что устройство входит в Apple ID ребёнка из семейной группы.
3. **Block:** выбрать приложение в `FamilyActivityPicker` → «Поставить щит». Ожидаемо: иконка затемнена,
   при запуске — системный экран-заглушка.
4. **Grant:** выбрать 15 минут → «Выдать время». Ожидаемо: в журнале `granted …`,
   «Мониторинг: активен», «Конец разрешения: <время>»; приложение открывается.
5. **Уже открытое приложение:** не закрывая развлекательное приложение, дождаться конца интервала.
   Ожидаемо: система перекрывает его щитом без перезапуска. (Это проверка OP-05 на iOS.)
6. **Expire:** после конца интервала запустить приложение снова. Ожидаемо: щит.
7. **Перезагрузка:** перезагрузить iPhone, не открывая probe. Ожидаемо: щит сохраняется;
   если нет — self-heal сработает при первом запуске probe, и это надо записать как ограничение.
8. **Офлайн:** авиарежим на всё время аренды. Ожидаемо: возврат щита не зависит от сети.
9. **Анти-удаление:** попытаться удалить probe на детском аккаунте. Ожидаемо: система требует
   подтверждение родителя (Family Controls).
10. **Журнал:** сравнить запланированное время конца и фактическое `intervalDidEnd` — это и есть
    измерение «колбэк приходит при использовании устройства».

### Критерии успеха

| # | Критерий | Как проверить |
|---|---|---|
| S1 | Авторизация `.child` получена без MDM | статус `approved` |
| S2 | Щит блокирует выбранное приложение | приложение не открывается, виден системный экран |
| S3 | Невыбранное приложение работает | запуск любого другого приложения |
| S4 | Снятие щита возвращает доступ | приложение открывается |
| S5 | По истечении интервала щит возвращается **без запуска приложения** | свернуть и ждать |
| S6 | Поведение при перезагрузке | перезагрузить, проверить до запуска приложения |
| S7 | Поведение офлайн | авиарежим, повторить S5 |
| S8 | Ребёнок не может удалить приложение | попытаться удалить на детском аккаунте (Apple: нельзя) |
| S9 | Смена системного времени не продлевает | перевести часы назад/вперёд, проверить |

### Критерии провала

- Авторизация невозможна без MDM → FND-001 опровергнут, переходим к IOS-POC-011.
- Щит ставится, но не снимается программно → «Grant» невозможен, нужен другой механизм.
- Щит не возвращается после истечения в течение разумного окна (>15 мин простоя) → «Expire» ненадёжен,
  фиксируем как ограничение и рассматриваем MDM/профиль как страховку.

### Негативные сценарии (обязательны)

- Удалить приложение на детском аккаунте (ожидается запрет).
- Отозвать авторизацию в Настройках (ожидается: щит исчезает; приложение должно это показать).
- Перезагрузка + перевод часов назад.
- Офлайн-режим на всё время лиза.

## Сценарий 1 — MDM (только если сценарий 2 не прошёл)

Отдельный, независимый эксперимент: `InstallProfile` (профиль с `blockedAppBundleIDs`) → `RemoveProfile`
→ `InstallProfile`. Он проверяет только MDM-путь и **не смешивается** с Screen Time: профиль нельзя снять
через `ManagedSettingsStore`, это и было логической ошибкой прежней версии PoC (FND-002).

Для этого сценария нужны: supervised iPhone (Apple Configurator **стирает устройство**), Mac, кабель,
APNs-сертификат MDM, MDM-сервер (NanoMDM). **Согласие на стирание запрашивается только после провала
сценария 2.**

## Ограничения, известные заранее

1. Щит — это оверлей, а не завершение процесса: уже открытое приложение не «убивается», оно
   перекрывается системой при следующем запуске.
2. Колбэки `DeviceActivityMonitor` вызываются, «когда устройство используется»; точность до секунды не
   гарантирована.
3. `DeviceActivityReport` не отдаёт сырые длительности наружу — учёт времени остаётся локальным.
4. Приложение, авторизованное как `.individual`, ребёнок может удалить; защита действует только для
   `.child` (Apple, Family Controls).
