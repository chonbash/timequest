# WIN-POC-010 — точечный AppLocker (без MDM, без AuditOnly)

**Статус:** код готов; прогон 1 выполнен на Windows 11 Pro ARM64 (см. `poc-results/WIN-POC-010/REPORT-run1.md`),
после независимого ревью исправлены дефекты и добавлены сценарии. **Прогон 2 не выполнен.**
**Дата:** 2026-11-30
**Закрывает:** FND-003 (редакции), FND-005 (модель изменения политики)

## Быстрый запуск (единая точка входа)

Скопировать этот каталог в Windows, например в `C:\TimeQuestPoC`, затем от администратора:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File C:\TimeQuestPoC\Run-TimeQuestPoC.ps1
```

После перезагрузки — та же команда. Результаты: `C:\TimeQuestPoC\results` (включая `REPORT.md`).
Аварийное восстановление: та же команда с ключом `-Recover`.

Скрипт сам: проверяет права администратора, определяет параметры ОС, проверяет AppLocker/AppIDSvc,
проводит диагностику, сохраняет исходную политику, спрашивает подтверждение, создаёт `tqchild`,
проверяет запуск тестового приложения ДО правил, выполняет сценарии W1–W10, оставляет маркер для
проверки после перезагрузки, затем возвращает политику и формирует отчёт. Пароли не запрашиваются.

## Что проверяется

1. Работает ли AppLocker на **Windows Home** после KB5024351 (Microsoft: «Windows 10 versions 2004 and newer
   and all Windows 11 versions no longer require a specific edition of Windows to enforce AppLocker policies»).
2. Можно ли управлять **одним** правилом, не затрагивая чужие (read-modify-write по GUID правила).
3. Что происходит с **уже запущенным** приложением при появлении запрета и при его снятии.
4. Возвращается ли запрет по таймеру и переживает ли он перезагрузку/офлайн.

## Файлы

| Файл | Назначение |
|---|---|
| `Run-TimeQuestPoC.ps1` | единая точка входа: preflight, baseline, setup, тесты, перезагрузка, отчёт |
| `run-applocker-tests.ps1` | фазы setup / tests / reboot / afterReboot / restore; сценарии W0–W18 |
| `TimeQuestAppLocker.ps1` | Apply / Remove / Status / Backup / Restore / Dump для одного Deny-правила + Allow-базы |
| `Invoke-TimeQuestExpiry.ps1` | истечение: вернуть запрет и закрыть уже запущенное приложение (graceful → terminate) |
| `run-vm-poc.sh` | хост-оркестратор через `vmrun` (креды только из окружения) |
| `Set-TimeQuestExpiry.ps1` | исторический скрипт планировщика (заменён сценарием W4/W15) |
| этот README | порядок эксперимента и критерии |

## Как устроено управление правилом

- GUID правила детерминирован: `MD5("timequest|<path>|<sid>")` → повторный `Apply` **обновляет**, а не дублирует.
- `Apply`/`Remove` читают **локальную** политику (`Get-AppLockerPolicy -Local -Xml`), меняют только свои узлы,
  записывают обратно (`Set-AppLockerPolicy -Xml`). Чужие правила остаются в документе; `W6` сравнивает
  их отпечаток (SHA256), а не только количество.
- **Критично:** AppLocker — allowlist с implicit deny. Одно Deny-правило в пустой коллекции включает
  enforcement и блокирует **всё для всех** (это и был FAIL W2 в прогоне 1). Поэтому `Apply` добавляет
  Allow-базу: `Path="*"` для Everyone в коллекции Exe и «все подписанные пакетные приложения» в Appx.
  Deny обрабатывается раньше Allow, поэтому блокируется только цель.
- `Remove` удаляет Deny и, если других наших Deny не осталось, Allow-базу: политика возвращается к
  исходному состоянию, а не к «разрешено всё».
- Правило адресуется `UserOrGroupSid`, то есть действует на учётную запись ребёнка, а не на всю машину.

## Подготовка изолированной VM

1. Windows 11 **Home** (первый прогон) и Windows 11 **Pro** (второй) — две чистые VM.
2. Две учётные записи: `parent` (администратор) и `child` (стандартный пользователь, **не** админ).
3. Тестовое приложение: любой портативный `.exe` (например, распакованный 7-Zip или простой игровой билд),
   путь фиксируется.
4. Снимок VM до эксперимента — чтобы откатывать состояние политики.

SID ребёнка:

```powershell
(New-Object System.Security.Principal.NTAccount("$env:COMPUTERNAME\child")).Translate(
  [System.Security.Principal.SecurityIdentifier]).Value
```

## Сценарий

```powershell
# 0. До эксперимента: сколько правил в коллекции Exe
(Get-AppLockerPolicy -Effective -Xml) | Out-Null
Get-AppLockerPolicy -Effective | Get-AppLockerRule | Where-Object { $_.CollectionType -eq 'Exe' } | Measure-Object

# 1. Block
.\TimeQuestAppLocker.ps1 -Action Apply -ExePath 'C:\Games\test\app.exe' -UserSid 'S-1-5-21-...'

# 2. Статус и подтверждение
.\TimeQuestAppLocker.ps1 -Action Status -ExePath 'C:\Games\test\app.exe' -UserSid 'S-1-5-21-...'
Get-WinEvent -LogName 'Microsoft-Windows-AppLocker/EXE and DLL' -MaxEvents 20

# 3. Grant
.\TimeQuestAppLocker.ps1 -Action Remove -ExePath 'C:\Games\test\app.exe' -UserSid 'S-1-5-21-...'

# 4. Expire (таймер)
.\Set-TimeQuestExpiry.ps1 -InSeconds 120 -ExePath 'C:\Games\test\app.exe' -UserSid 'S-1-5-21-...'
```

## Матрица проверок

| ID | Проверка | Ожидание | Как фиксируется |
|---|---|---|---|
| W0 | Базовая линия: testapp, eduapp, guiapp запускаются под ребёнком | все launched | результат запуска |
| W1 | Запуск развлекательного приложения под ребёнком после `Apply` | отказ, событие 8004 или текст блокировки | запуск + журнал |
| W2 | То же приложение под администратором | запускается (правило только для SID ребёнка) | запуск |
| W3 | `Remove` → запуск | разрешён | запуск |
| W4 | Истечение разрешения по таймеру | запрет снят | запуск после таймера |
| W5 | Уже запущенный процесс при возврате запрета | продолжает работать (ограничение AppLocker) | процесс + новый запуск |
| W6 | Чужие правила | отпечаток не изменился, наших правил 3 | XML до/после |
| W7 | Офлайн | запрет действует | запуск с отключённым адаптером |
| W8 | Остановка `AppIDSvc` | состояние службы зафиксировано; иначе INVALID | служба + запуск |
| W9 | Перезагрузка | запрет действует сразу после ребута; окно до старта службы фиксируется | запуск + состояние службы |
| W10 | Стандартный пользователь пытается отключить | 3 отказа (служба, политика, задача) | вывод из-под ребёнка |
| W11 | Откат политики | число правил = baseline | XML |
| W12 | **Учебное приложение под запретом** | запускается | запуск eduapp |
| W14 | Копия приложения по другому пути | **не** блокируется (path-правило) — фиксируется как ограничение | запуск копии |
| W15 | **Автовозврат запрета по таймеру** | до — запуск, после — отказ | задача + запуск |
| W16 | **Истечение закрывает уже запущенное приложение** | процесс завершён, новый запуск запрещён | `Invoke-TimeQuestExpiry` + JSON |
| W17 | **Изоляция**: учебное приложение и процесс другого пользователя | не затронуты | PID до/после |
| W18 | `Test-AppLockerPolicy` по пользователям | child=Denied, edu=Allowed, admin=Allowed | таблица решений |

## Критерии успеха / провала

**Успех:** W1, W2, W4, W6, W7, W8, W9, W10 выполняются. Тогда Windows автоматизируется без MDM и без
Enterprise-редакции.

**Провал (любой пункт):** Home не применяет политику (опровергает KB5024351 на практике — тогда нужна Pro);
правило не удаляется без затрагивания чужих; таймер не возвращает запрет; офлайн-политика не действует.

## Прогон 2 — как выполнить

На хосте (macOS). Пароли задаются только в вашем терминале и в репозиторий не попадают:

```bash
cd research/poc/windows/applocker
export VMPASS='пароль шифрования ВМ'
export GUEST_USER='локальный администратор гостя'
export GUEST_PASS='его пароль'

./run-vm-poc.sh snapshot          # если снимка TimeQuest-pre-poc ещё нет
./run-vm-poc.sh discover          # только чтение: ОС, службы, baseline
./run-vm-poc.sh setup             # testapp/eduapp/guiapp, tqchild, baseline
CONSENT_APPLY=YES ./run-vm-poc.sh tests      # изменяет политику, ~5–6 минут
./run-vm-poc.sh reboot            # перезагрузка + W9
./run-vm-poc.sh restore           # откат политики
./run-vm-poc.sh collect           # забрать результаты в poc-results/WIN-POC-010
```

Альтернатива внутри гостя (одна команда, как в прогоне 1):
`powershell -NoProfile -ExecutionPolicy Bypass -File C:\TimeQuest\bin\Run-TimeQuestPoC.ps1 -Force`.

Обязательные артефакты прогона 2: `win-poc-010-tests-*.json`, `win-poc-010-tests-*.md`,
`local-policy-after-apply.xml`, `status-after-apply.txt`, `expiry-w16.json`, `expiry-w17.json`,
`w10-child-attempt.txt`, `win-poc-010-afterReboot-*.json`, `REPORT.md`.

Если прогон прервался: `./run-vm-poc.sh restore` (в госте — `Run-TimeQuestPoC.ps1 -Recover`).

## Известные ограничения (проверяются, а не предполагаются)

1. AppLocker блокирует **запуск**, но не завершает уже работающий процесс → «Expire» не останавливает игру,
   начатую до истечения. Это надо проверить в W3/W7 и, если подтвердится, зафиксировать как ограничение
   платформы, а не скрывать.
2. Правило по пути обходится копированием/переименованием (W12). Хэш-правило ломается при каждом обновлении
   игры; publisher-правило требует подписи. Выбор условия — отдельное решение после W12.
3. Для реального «мягкого» завершения приложения нужен отдельный агент (не AppLocker).
