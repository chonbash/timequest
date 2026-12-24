# WIN-POC-010 — отчёт о фактическом поведении AppLocker

Дата: 2026-11-30 17:51:09
ОС: Microsoft Windows 11 Pro build 26200 (ARM 64-bit Processor), PS 5.1.26100.9974
Правил в политике до теста: 0
Итог: PASS=9, FAIL=3, INFO=1

| ID | Сценарий | Ожидание | Факт | Вердикт |
|---|---|---|---|---|
| W0 | Базовая линия: приложение запускается без правил | launched=true, alive=true | launched=True alive=True err= | PASS |
| W1 | Блокировка приложения для пользователя | launch denied + event 8004 или текст блокировки | launched=False alive=False err=This command cannot be run due to the error: This program is blocked by group policy. For more information, contact your system administrator.; events= | PASS |
| W2 | Администратор может запускать то же приложение | launched=true | This command cannot be run due to the error: This program is blocked by group policy. For more information, contact your system administrator. | FAIL |
| W6 | Число правил = baseline + 1 | 1 | actual=1 | PASS |
| W3 | После Remove приложение снова запускается | launched=true | launched=True alive=True | PASS |
| W4 | По таймеру ограничение снимается | launched=true after expiry | launched=True alive=True | PASS |
| W5 | Уже запущенный процесс не завершается; новый запуск блокируется | old alive=true, new launched=false | oldBefore=True oldStillRunning=True newLaunched=False | PASS |
| W7 | Запрет действует без сети | launched=false | launched=False err=This command cannot be run due to the error: This program is blocked by group policy. For more information, contact your system administrator. | PASS |
| W8 | Остановка AppIDSvc администратором снимает запрет (обход) | enforcement depends on service | blockedBefore=True launchedWhileStopped=False blockedAfterRestart=True | INFO |
| W10 | Стандартный пользователь не может отключить службу/политику/задачу | all DENIED | launch error: This command cannot be run due to the error: The directory name is invalid. | FAIL |
| W9 | Правило и запрет сохраняются после перезагрузки | launched=false | AppIDSvc=Stopped launched=True | FAIL |
| W11 | Исходная политика восстановлена | rules=0 | rules=0 | PASS |
| W11b | Приложение снова запускается после отката | launched=true | launched=True | PASS |

## Что это значит
- Уже запущенное приложение: PASS — oldBefore=True oldStillRunning=True newLaunched=False
- Остановка AppIDSvc: INFO — blockedBefore=True launchedWhileStopped=False blockedAfterRestart=True
- Попытка отключения без прав: FAIL — launch error: This command cannot be run due to the error: The directory name is invalid.
