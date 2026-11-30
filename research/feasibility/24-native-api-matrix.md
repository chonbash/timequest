# 24 — Native Device Management API Matrix

**Дата:** 2026-11-30
**Роль:** исследование системных интерфейсов управления (Reuse First)
**Диапазон доказательств:** EVD-1200…EVD-1299
**Правила:** в ячейках — конкретный API/команда/узел CSP, а не «системные механизмы». Если API нет —
`UNSUPPORTED`, если не удалось подтвердить — `UNKNOWN`. Отправка команды не считается применением
политики: подтверждение вынесено в отдельную колонку операции OP-12.

## 0. Легенда

| Код | Значение |
|---|---|
| `C` | CONFIRMED — официальная спецификация/документация с точным именем API |
| `C*` | CONFIRMED, но требуется режим (supervised / device owner / edition) |
| `U` | UNOFFICIAL — работает только через devmode/приватные привилегии |
| `X` | UNSUPPORTED — есть доказательство отсутствия |
| `?` | UNKNOWN |

Платформы: **iOS** (iPhone, supervised), **macOS**, **Win** (Windows 10/11 Pro+), **And** (Android/Android TV
device owner), **webOS**, **Tizen**, **Console** (Xbox/PS/Switch).

## 1. Матрица операций

| ID | Операция | iOS | macOS | Win | And | webOS | Tizen | Console |
|---|---|---|---|---|---|---|---|---|
| OP-01 | Регистрация устройства | `C` FamilyControls-авторизация `.child` **без MDM и без стирания** (EVD-1103); `C*` MDM CheckIn — только если понадобится (EVD-1201, 1210) | `C*` supervision через Device Enrollment (macOS 11+), **ABM не требуется** (EVD-1302) | `C*` OMA-DM enrollment, Pro+ (EVD-1220) | `C*` device owner через QR/ADB после factory reset (`DevicePolicyManager.ACTION_PROVISION_MANAGED_DEVICE`) | `U` Developer Mode + `ares-setup-device` (EVD-1240) | `U` Tizen Studio `sdb connect`, developer mode | `X` |
| OP-02 | Список приложений | `C` `InstalledApplicationList` (iOS 5.0+) (EVD-1203) | `C` `InstalledApplicationList` (macOS 10.7+) (EVD-1203) | `C` AppLocker CSP не даёт инвентарь; `C` MDM `Inventory` через OMA-DM узлы `EnterpriseAppManagement` (частично) (EVD-1221) | `C` `DevicePolicyManager.getInstalledPackages`? нет — `PackageManager` в DPC + `setPackagesSuspended` требует имён | `U` `luna://com.webos.applicationManager/listApps` (devmode) | `U` `sdb shell` + `appinfo` | `X` |
| OP-03 | Запрет приложения | `C` **FamilyControls `ManagedSettings.shield.applications`** — без MDM/supervision (EVD-1103, 1301); дополнительно `C*` MDM `blockedAppBundleIDs` (supervised, deprecated 27.0) и `app.settings` (27.0+) | `C*` `app.settings` → `Allowed.DeniedBinaries[]` с `PathPrefix`/`TeamID`/`SigningID` (macOS 27.0, supervised) (EVD-1204) | `C` `./Vendor/MSFT/AppLocker/ApplicationLaunchRestrictions/{Grouping}/EXE/Policy` — **любая редакция** Win10 2004+/Win11 при KB5024351 (EVD-1303) | `C*` `setPackagesSuspended(pkg, true)` (profile/device owner, API 24+) или `setApplicationHidden` (device owner) (EVD-1230) | `U` `luna://com.webos.applicationManager/launch` не блокирует; закрытие — `dev/closeByAppId` только devmode (EVD-1241) | `U` `kill` требует partner-привилегию `appmanager.kill` (EVD-1250) | `X` только нативные лимиты вендора |
| OP-04 | Снятие запрета | `C*` обновить профиль/декларацию (`InstallProfile`/DM) или `RemoveProfile` (EVD-1205) | `C*` то же | `C*` заменить policy XML без правила или `EnforcementMode=AuditOnly` | `C*` `setPackagesSuspended(..., false)` / `setApplicationHidden(..., false)` | `U` нет политики — нечего снимать | `U` — | `X` |
| OP-05 | Ограничить уже запущенное | `C*` shield применяется «на лету» только Screen Time API (не MDM); MDM-блок действует на запуск (EVD-1206) | `C*` аналогично (ALR действует на запуск) | `C*` AppLocker не завершает уже запущенный процесс (EVD-1223) | `C` `setPackagesSuspended` — система приостанавливает пакет, активность завершается системой | `U` `dev/closeByAppId` | `U` `kill()` partner | `X` |
| OP-06 | Веб-ресурс | `C` профиль `com.apple.webcontent-filter` (FilterType=Plugin/BuiltIn) или `WebContentFilter` (EVD-1207) | `C` тот же payload (macOS 10.7+) | `C` политика Edge/`WebThreatDefense` + `./Vendor/MSFT/Policy/Config/Browser/*` (частично) | `C` `setRecommendedGlobalProxy`/`setPermittedCrossProfileIntentFilters` — не фильтр; нужен VPN/DNS | `X` | `X` | `X` |
| OP-07 | Время использования | `X` в MDM; только Screen Time `DeviceActivityReport` (не экспортируется) (EVD-1208) | `X` в MDM; только Screen Time UI | `?` нет в MDM; нужен агент (`GetForegroundWindow`+`GetLastInputInfo`) | `C*` `UsageStatsManager` с `PACKAGE_USAGE_STATS` (пользовательский грант) | `X` | `X` `getAppsUsageInfo` только mobile | `X` |
| OP-08 | Политика удалённо | `C` `InstallProfile` / DM declaration (EVD-1205) | `C` `InstallProfile`/DM | `C` OMA-DM `Replace` на узле CSP (EVD-1222) | `C` DPC получает команду через свой сервер (push/FCM) → вызывает DPM | `X` | `X` | `X` |
| OP-09 | Авто-восстановление по времени | `X` MDM не имеет расписаний; `C*` Screen Time `DeviceActivitySchedule` + `intervalDidEnd` (EVD-1209) | `X` MDM; `C` нативный App Limit | `X` MDM; `?` агент/планировщик | `X` DPM не имеет таймеров; нужен DPC | `X` | `X` | `X` |
| OP-10 | Политика без сервера | `C*` профиль/декларация уже на устройстве → действует офлайн (EVD-1205) | `C*` то же | `C*` локальный AppLocker policy (если edition поддерживает) / закэшированная CSP | `C*` device owner политика локальна | `X` | `X` | `X` |
| OP-11 | Текущее состояние политики | `C` `ProfileList` + `device.restrictions.list` (EVD-1211) | `C` `ProfileList` | `C` OMA-DM `Get` на узле CSP | `C` `DevicePolicyManager` getters | `U` `luna-send` запросы | `U` | `X` |
| OP-12 | Подтверждение применения | `C` `ProfileList` (наличие/версия), `InstalledApplicationList`, `DeviceInformation`; для DM — `StatusReport` (EVD-1212) | `C` то же | `C` OMA-DM `Exec`/`Get` + `SyncML` статус; AppLocker пишет события 800x в журнал | `C` DPC получает результат вызова DPM + `DevicePolicyManager` state | `X` | `X` | `X` |
| OP-13 | Защита конфигурации от удаления | `C` Apple: авторизованное родителем приложение ребёнок удалить не может (EVD-1103); MDM-профиль — только при supervised (EVD-1213) | `C*` supervised даёт защиту payload'ов, но enrollment-профиль снимается **администратором**; неудаляемость — только ADE/ABM (EVD-1302) | `C*` MDM-политика; локальный админ может снять | `C*` device owner нельзя удалить без factory reset (`setUninstallBlocked` для приложений) | `X` devmode отключается | `X` | `X` |
| OP-14 | Аварийная разблокировка | `C` `RemoveProfile`/замена профиля; офлайн — только Screen Time passcode/«Ask for more time» | `C` замена профиля | `C` `Replace` CSP / `EnforcementMode=AuditOnly` | `C` DPM вызов | `X` | `X` | `X` |

## 2. Apple: конкретные интерфейсы

### 2.1 Регистрация (OP-01)

`com.apple.mdm` payload: обязательные `IdentityCertificateUUID`, `Topic` (`com.apple.mgmt.External.<uuid>`),
`ServerURL` (`https://…`), опционально `CheckInURL`, `SignMessage`. Устройство обращается к CheckIn URL с
`MessageType=Authenticate` (первый раз) и `TokenUpdate` (push-токен). Требуется APNs-сертификат MDM.

Подготовка: **Apple Configurator → Prepare → Manual → Supervise devices → Enroll in MDM server**.
Официально: супервизия вручную возможна без ABM, но **устройство стирается**; при последующем
user-initiated enrollment пользователь может снять управление — значит MDM-профиль нужно ставить на
этапе Prepare, а не после (EVD-1210).

### 2.2 Запрет приложения (OP-03) — два поколения

**Сейчас (iOS 15…26):** профиль `com.apple.applicationaccess`, ключ `blockedAppBundleIDs`:

```xml
<key>PayloadType</key><string>com.apple.applicationaccess</string>
<key>PayloadIdentifier</key><string>com.timequest.block</string>
<key>PayloadUUID</key><string>…</string>
<key>PayloadVersion</key><integer>1</integer>
<key>blockedAppBundleIDs</key>
<array>
  <string>com.google.ios.youtube</string>
  <string>com.zhiliaoapp.musically</string>
</array>
```

Официальный текст: «prevents showing or launching apps with bundle IDs in the array… applies to App Store
apps, marketplace apps, and locally installed apps». Требования: **supervised**, user enrollment запрещён,
macOS — `n/a`. **Deprecated в 27.0** (EVD-1202).

**С iOS/iPadOS/tvOS/macOS 27:** декларация `com.apple.configuration.app.settings`, только supervised:

```json
{
  "Type": "com.apple.configuration.app.settings",
  "Identifier": "AF389B6F-5784-4DB6-BEFF-EA6D689BD4BB",
  "ServerToken": "A5CA3371-559E-44B4-B9ED-A0A7DFEC1945",
  "Payload": { "Allowed": { "DeniedApps": [ { "AppIdentifier": "com.google.ios.youtube" } ] } }
}
```

Для macOS `DeniedApps` — `introduced: n/a`, поэтому на Mac используется `DeniedBinaries`:

```json
{ "Payload": { "Allowed": { "DeniedBinaries": [ { "PathPrefix": "/Applications/YouTube.app" } ] } } }
```

Поддерживаемые селекторы: `CDHash`, `SigningID`, `TeamID`, `PathPrefix`, `SigningState` (EVD-1204).

### 2.3 Инвентарь (OP-02) и подтверждение (OP-12)

```xml
<plist><dict>
  <key>RequestType</key><string>InstalledApplicationList</string>
  <key>ManagedAppsOnly</key><false/>
</dict></plist>
```

Ответ содержит `Identifier`, `Name`, `Version`, `ShortVersion`, `BundleSize`, `DynamicSize`, `IsValidated`.
Требуется право `AllowQueryApplications`. `ProfileList` возвращает установленные профили с `PayloadDisplayName`,
`PayloadIdentifier`, `PayloadVersion` — это и есть подтверждение применения политики (EVD-1212).

### 2.4 Декларативное управление

`DeclarativeManagement` (`RequestType=DeclarativeManagement`) + `StatusReport`-подписки. NanoMDM
поддерживает DM через флаг `-dm`, проксируя запросы (`declaration-items`, `status`) на отдельный
DDM-endpoint (EVD-1245) — то есть NanoMDM **не** является DDM-сервером сам по себе.

## 3. Windows: OMA-DM и AppLocker CSP

**Enrollment:** OMA-DM, требует Windows **Pro/Enterprise/Education** (Home не поддерживается); MDM-сервер
должен отдать bootstrap-`SyncML` и доверенный сертификат.

**Запрет приложения (OP-03):**

```
./Vendor/MSFT/AppLocker/ApplicationLaunchRestrictions/{Grouping}/EXE/Policy
```

`Grouping` — произвольный идентификатор (например `TimeQuest`). Значение — XML AppLocker-политики:

```xml
<RuleCollection Type="Exe" EnforcementMode="Enabled">
  <FilePathRule Id="11111111-1111-1111-1111-111111111111"
                Name="Block YouTube app" Description="" UserOrGroupSid="S-1-1-0" Action="Deny">
    <Conditions>
      <FilePathCondition Path="%OSDRIVE%\Users\*\AppData\Local\Programs\*\*.exe"/>
    </Conditions>
  </FilePathRule>
</RuleCollection>
```

Доступные условия: `FilePathCondition`, `FileHashCondition`, `FilePublisherCondition`. Узлы:
`EXE/Policy`, `DLL/Policy`, `MSI/Policy`, `Script/Policy`, `StoreApps/Policy`, плюс `EnforcementMode`
и `NonInteractiveProcessEnforcement`. **Редакции:** с KB5024351 «Windows 10 versions 2004 and newer and all Windows 11 versions no longer require a
specific edition of Windows to enforce AppLocker policies» (EVD-1303). То есть Home тоже применяет политику;
Pro/Enterprise/Education — это требование **MDM-регистрации**, а не AppLocker.

Важно: в том же CSP есть отдельная ветка `./Vendor/MSFT/AppLocker/FamilySafety/{Grouping}` — Microsoft
использует AppLocker как механизм для собственных лимитов Family Safety. Это подтверждает, что
AppLocker — правильный слой, а не «энтерпрайзный излишек».

**Подтверждение (OP-12):** OMA-DM `Get` на узле + журнал `Microsoft-Windows-AppLocker/EXE and DLL`
(события 8003/8004 блокировки). Отсутствие ошибки SyncML не доказывает применение.

**Ограничения:** AppLocker не завершает уже запущенный процесс (OP-05), не считает время (OP-07), не имеет
расписаний (OP-09).

## 4. Android / Android TV

- Enrollment: `DevicePolicyManager.ACTION_PROVISION_MANAGED_DEVICE` через QR/NFC/ADB, обязателен
  **factory reset**; альтернатива — Android Management API (облачный EMM, требует enterprise).
- `setPackagesSuspended(ComponentName admin, String[] packageNames, boolean suspended)` — «Called by device
  or profile owners to suspend packages for this user» (API 24+). Приостанавливает пакет, система завершает
  его активности — это единственный из рассмотренных механизмов, который реально ограничивает уже
  запущенное приложение (OP-05).
- `setApplicationHidden(ComponentName admin, String packageName, boolean hidden)` — скрывает/блокирует пакет.
- `setUninstallBlocked(admin, packageName, true)` — защита управляющего приложения (OP-13).
- Время: `UsageStatsManager` + `PACKAGE_USAGE_STATS` (грант в Settings) — только для приложения на устройстве.
- Android TV / Google TV: device owner технически возможен, но на retail-устройствах Google TV
  provisioning DPC не гарантирован → `?`; требует проверки на конкретной модели.

## 5. LG webOS

- `dev-manager-desktop` (Apache-2.0) и `ares-cli` работают через **Developer Mode**: аккаунт LG, приложение
  Developer Mode, SSH-ключ, `ares-setup-device`.
- Команды: `luna://com.webos.applicationManager/launch`, `listApps`; закрытие —
  `luna://com.webos.applicationManager/dev/closeByAppId` (только devmode).
- Нет политики и расписаний, но есть `getForegroundAppInfo` и закрытие приложения — этого может хватить
  для «мягкого» контроля. Developer Mode-сессия ограничена (~1000 часов, продление вручную).
  Статус: **проверяется** (WEBOS-POC-001), а не исключается.

## 6. Samsung Tizen

- `sdb` + Tizen Studio, developer mode на ТВ. `getAppsInfo()`/`launchAppControl()` доступны приложению
  **на** ТВ; `kill()` требует привилегию уровня `partner` (`appmanager.kill`), недоступную обычному
  приложению. `getAppsUsageInfo()` — только mobile (`NotSupportedError`).
- Управления по сети нет. Статус: `U`/`X`.

## 7. Консоли

Xbox: лимиты и per-app ограничения задаются в семейной группе Microsoft (включая YouTube/Netflix), но
публичного API нет (EVD-1104-контекст: Family Safety API отсутствует; приложение для Windows выводится).
PlayStation: дневные лимиты и «Ask for More Playtime» в семейном аккаунте, API нет. Nintendo: ограничения
**на консоль, а не на пользователя**, приложение родительского контроля, API нет. Все три — `X` для
программного управления, кроме ручных действий родителя.

## 8. Что системный слой принципиально не умеет

| Пробел | Следствие |
|---|---|
| OP-07 нигде в MDM | Учёт времени остаётся задачей агента/Screen Time; MDM не даёт времени использования |
| OP-09 нет ни в Apple MDM, ни в OMA-DM | «Истечение временного разрешения» нельзя сделать только профилем — нужен локальный таймер (Screen Time `DeviceActivitySchedule`, агент, DPC) |
| OP-05 Apple MDM не умеет | Блокировка — только на запуск; уже открытое приложение продолжает работать |
| OP-01 стоит стирания устройства | Для семьи это разовый, но реальный барьер: Prepare стирает iPhone/Mac |
| APNs/сертификаты | Без APNs-сертификата MDM не может будить устройство; команда ждёт очередного контакта |

Это не отменяет Reuse First: системный слой закрывает OP-01…04, 06, 08, 10…14, а OP-05/07/09 остаются
за прикладным агентом или Screen Time API. Именно такое разделение и предлагается в 26-м документе.

## 9. Исправления по результатам ревью (FND-001…006)

| FND | Что было неверно | Исправление |
|---|---|---|
| FND-001 | MDM подразумевался как основной путь iOS | Основной путь — **FamilyControls + ManagedSettings + DeviceActivity без MDM, supervision и стирания**. MDM — резерв, проверяется только при провале IOS-POC-010 |
| FND-002 | PoC смешивал блокировку профилем и снятие через `ManagedSettingsStore` | Разделено: IOS-POC-010 (Screen Time, приоритет) и IOS-POC-011 (MDM: `InstallProfile`→`RemoveProfile`→`InstallProfile`) |
| FND-003 | «AppLocker только Pro/Enterprise/Education» | Неверно: с **KB5024351** редакция не требуется на Win10 2004+/Win11. Отдельно остаётся требование **MDM-регистрации** (Pro+) |
| FND-004 | «macOS supervision только через ABM» | Неверно: macOS 11+ supervised при Device Enrollment без ABM. Неудаляемость профиля — отдельное свойство ADE |
| FND-005 | `Set-AppLockerPolicy -Merge` как универсальное снятие; глобальный `AuditOnly` | Точечное правило с GUID, read-modify-write, адресация по `UserOrGroupSid`; `AuditOnly` не используется |
| FND-006 | webOS исключён из-за отсутствия MDM | Не исключается: проверяются активное приложение, закрытие, удержание, продление devmode, связка с сетью |

Ссылки: EVD-1301 (FamilyControls/ManagedSettings), EVD-1302 (Apple supervision без ABM), EVD-1303 (Microsoft
KB5024351), EVD-1304 (AppLocker rule management).
