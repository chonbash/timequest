# MAC-POC-009 — Device Enrollment без ABM + проверка DeniedBinaries

**Статус:** ИНСТРУКЦИЯ ГОТОВА. **Не выполнялась** — нужен MDM-сервер и согласие владельца на установку профиля.
**Дата:** 2026-11-30
**Закрывает:** FND-004 (supervision ≠ enrollment ≠ ADE ≠ защита от удаления)

## 1. Что доказано документально, а что нет

| Утверждение | Статус | Источник |
|---|---|---|
| macOS 11+ становится **supervised** при Device Enrollment (account-driven, profile-based) или ADE | ДОКАЗАНО | Apple Platform Deployment, «About Apple device supervision»: «Mac computers are also supervised if they: Have macOS 11 or later and enrol … using account-driven Device Enrolment, profile-based Device Enrolment or Automated Device Enrolment» |
| Supervision Mac **не требует ABM** | ДОКАЗАНО | там же: перечислены три способа, ABM не обязателен |
| При удалении enrollment-профиля удаляются все конфигурационные профили | ДОКАЗАНО | там же: «when a user removes an enrollment profile, all configuration profiles … are removed with it» |
| Профиль **неудаляем** | ТОЛЬКО через ABM/ADE | в документации Apple неудаляемость привязана к ADE; для Device Enrollment профиль снимается администратором |
| `DeniedBinaries` (блокировка приложений по подписи/пути) | **ТРЕБУЕТ macOS 27** | `com.apple.configuration.app.settings`: macOS `introduced: 27.0`, supervised |

**Следствие:** на текущей macOS 26.x блокировки приложений через декларации **нет**. Есть только Screen
Time (вручную). Поэтому MAC-POC-009 делится на две части: enrollment/supervision (можно проверить сейчас) и
DeniedBinaries (после обновления до macOS 27).

## 1a. Что можно проверить на текущей macOS (26.x), не дожидаясь 27

| Механизм | Проверка сейчас | Команда / действие |
|---|---|---|
| Screen Time (App Limits, Downtime, Always Allowed) | Да, вручную | System Settings → Screen Time → App Limits; включить пароль Screen Time; проверить «Ask For More Time» |
| Пароль Screen Time как защита настроек | Да | задать пароль; попробовать изменить лимит без него |
| MDM-профиль ограничений (`allowAppInstallation=false`) | Да | установить профиль, попробовать установить приложение из App Store |
| Веб-фильтрация (`com.apple.webcontent-filter`) | Да | профиль с фильтром, открыть тестовый домен |
| Блокировка конкретного приложения системным профилем | **Нет на 26.x** | `blockedAppBundleIDs` — macOS `n/a`; `com.apple.app.lock` — iOS/tvOS |
| `DeniedBinaries` (декларация `app.settings`) | **Нет до 27** | отложено до обновления ОС |

**Вывод для текущей версии:** macOS закрывается только Screen Time (вручную) и агентским наблюдением.
Системной блокировки приложений нет — это фиксируется как ограничение платформы, а не как «PoC провален».

### Поиск реально установленного тестового приложения

```bash
mdfind "kMDItemKind == 'Application'" | head -30
APP="/Applications/<выбранное>.app"
/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$APP/Contents/Info.plist"
codesign -dv --verbose=4 "$APP" 2>&1 | egrep 'Identifier|TeamIdentifier|CDHash'
```

Эти три значения (bundle id, TeamID, CDHash) и есть параметры для `DeniedBinaries`; их нельзя выдумывать.

## 2. Часть A — enrollment без ABM (можно выполнить сейчас)

### Предусловия

- Mac ребёнка с macOS 11+ (проверить: `sw_vers -productVersion`).
- Локальный администратор на Mac (для установки профиля).
- MDM-сервер с публичным HTTPS. Для PoC достаточно NanoMDM:

```bash
git clone https://github.com/micromdm/nanomdm && cd nanomdm
go build ./cmd/nanomdm
./nanomdm -h          # посмотреть флаги: -api, -ca, -cert, -key, -http-listen
```

Требуется TLS-сертификат, которому доверяет Mac (для PoC — самоподписанный CA, установленный вручную).

### Шаги

1. Сгенерировать enrollment-профиль `.mobileconfig`, содержащий только `com.apple.mdm`:
   `IdentityCertificateUUID`, `Topic`, `ServerURL` (`https://<host>/v1/enroll`), `CheckInURL`,
   `SignMessage=false`, `AccessRights` (по умолчанию 8191).
2. Установить профиль: двойной клик → System Settings → Privacy & Security → Profiles → Install.
3. Проверить enrollment и supervision:

```bash
sudo profiles status -type enrollment
# ожидаемо: "Enrolled via DEP: No" и "MDM enrollment: Yes (User Approved)"
sudo profiles show -type enrollment | head -40
```

4. Проверить **удаляемость** (это и есть различие, которое нельзя путать):

```bash
# от администратора:
sudo profiles remove -identifier <profile-identifier>
# ожидаемо: профиль удаляется, все дочерние профили исчезают
# от стандартного пользователя:
profiles remove -identifier <profile-identifier>
# ожидаемо: отказ (нет прав)
```

### Критерии успеха части A

| # | Критерий |
|---|---|
| M1 | `profiles status -type enrollment` показывает MDM enrollment без ABM |
| M2 | Mac считается supervised (проверить профилем, требующим supervision: например, `allowAppInstallation=false` применяется) |
| M3 | Администратор может удалить профиль → значит защита от удаления без ABM **не** обеспечивается |
| M4 | Стандартный пользователь удалить профиль не может |

## 3. Часть B — DeniedBinaries (после macOS 27)

1. Выбрать **реально установленное** приложение (не предполагаемое). Пример:

```bash
mdfind "kMDItemKind == 'Application'" | head -20
APP="/Applications/<установленное>.app"
defaults read "$APP/Contents/Info" CFBundleIdentifier
codesign -dv --verbose=4 "$APP" 2>&1 | egrep 'TeamIdentifier|Identifier|CDHash'
```

2. Сформировать декларацию:

```json
{
  "Type": "com.apple.configuration.app.settings",
  "Identifier": "A1B2C3D4-0000-4000-8000-000000000001",
  "ServerToken": "A1B2C3D4-0000-4000-8000-000000000002",
  "Payload": { "Allowed": { "DeniedBinaries": [ { "PathPrefix": "/Applications/<установленное>.app" } ] } }
}
```

3. Доставить через MDM (DeclarativeManagement) и подтвердить: `sudo profiles show` / статус-репорт DDM,
   затем попытка запуска.

### Критерии успеха части B

| # | Критерий |
|---|---|
| M5 | Декларация принята устройством (status report содержит declaration, а не error) |
| M6 | Приложение не запускается |
| M7 | Снятие декларации возвращает запуск |
| M8 | Перезагрузка не снимает ограничение |
| M9 | Офлайн-поведение зафиксировано |

## 4. Чего этот PoC не делает

- Не отвечает на вопрос «нужен ли MDM для семьи»: macOS — P1, один ноутбук.
- Не проверяет автоматическое истечение: у деклараций нет таймера, нужен внешний планировщик.
- Не даёт защиты от удаления профиля без ABM.

## 5. Блокеры

1. macOS 27 отсутствует на устройстве → часть B заблокирована до обновления.
2. Нет MDM-сервера с доверенным TLS → нужен NanoMDM + сертификат (работы на ~1 час).
3. Нужно согласие владельца на установку enrollment-профиля на Mac ребёнка (стирание **не** требуется).
