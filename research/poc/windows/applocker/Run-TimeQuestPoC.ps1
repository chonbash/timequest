# TimeQuest — WIN-POC-010: единая точка входа для проверки AppLocker на Windows 11.
#
# Запуск (от администратора):
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\Run-TimeQuestPoC.ps1
#
# После перезагрузки — та же команда: скрипт увидит маркер и продолжит с проверки.
# Аварийное восстановление:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\Run-TimeQuestPoC.ps1 -Recover
#
# Пароли не требуются и нигде не запрашиваются: всё выполняется локально под текущей
# учётной записью администратора. Пароль тестового пользователя генерируется случайно
# и сохраняется только в results\state\child-credential.xml (внутри этой ВМ).

[CmdletBinding()]
param(
    [switch]$Recover,
    [switch]$Force,              # пропустить интерактивное подтверждение (для повторных прогонов)
    [int]$ExpirySeconds = 120    # через сколько секунд таймер возвращает запрет (W4)
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8; $OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

$Root = $PSScriptRoot
$Results = Join-Path $Root 'results'
$State = Join-Path $Results 'state'
foreach ($d in @($Results, $State)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }

$stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
Start-Transcript -Path (Join-Path $Results "transcript-$stamp.log") -Force | Out-Null

$markerReboot = Join-Path $State 'pending-reboot.json'
$markerDirty = Join-Path $State 'dirty.flag'
$baselineXml = Join-Path $Results 'baseline-policy.xml'

function Set-AppLockerPolicyFromXml([string]$xml) {
    # ВАЖНО: параметр -Xml у Set-AppLockerPolicy принимает ПУТЬ к файлу, а не строку XML.
    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("tq-policy-{0}.xml" -f ([guid]::NewGuid().ToString('N')))
    try {
        # UTF-8 без BOM: XML-парсер AppLocker не должен спотыкаться о BOM, а кириллица в именах правил сохраняется.
        [System.IO.File]::WriteAllText($tmp, $xml, (New-Object System.Text.UTF8Encoding($false)))
        Set-AppLockerPolicy -Xml $tmp -ErrorAction Stop
    } finally {
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    }
}

function Head([string]$t) {
    Write-Host ""
    Write-Host ("=== " + $t) -ForegroundColor Cyan
}

function Stop-With([int]$code, [string]$message) {
    Write-Host ""
    Write-Host $message -ForegroundColor Yellow
    try { Stop-Transcript | Out-Null } catch { }
    exit $code
}

function Test-Admin {
    return ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

function Get-LatestResult([string]$suffix) {
    Get-ChildItem -Path $Results -Filter "win-poc-010-$suffix-*.json" -ErrorAction SilentlyContinue |
        Sort-Object LastWriteTime -Descending | Select-Object -First 1
}

function Read-Results([string]$suffix) {
    $f = Get-LatestResult $suffix
    if ($null -eq $f) { return @() }
    $data = Get-Content -LiteralPath $f.FullName -Raw | ConvertFrom-Json
    return @($data)
}

# ------------------------------------------------------------------ preflight
function Invoke-Preflight {
    Head 'Предварительная диагностика'
    $os = Get-CimInstance Win32_OperatingSystem
    $cs = Get-CimInstance Win32_ComputerSystem
    $free = (Get-PSDrive -Name ($env:SystemDrive.Substring(0, 1))).Free / 1GB

    $report = [ordered]@{
        computer      = $env:COMPUTERNAME
        caption       = $os.Caption
        version       = $os.Version
        build         = $os.BuildNumber
        architecture  = $os.OSArchitecture
        processor     = $env:PROCESSOR_ARCHITECTURE
        psVersion     = $PSVersionTable.PSVersion.ToString()
        freeGB        = [math]::Round($free, 1)
        appLockerCmdlet = $null
        appIDSvc      = $null
        seclogon      = $null
        testExe       = $null
        baselineRules = $null
    }

    Write-Host ("  ОС:        {0} build {1} ({2})" -f $os.Caption, $os.BuildNumber, $os.OSArchitecture)
    Write-Host ("  PowerShell:{0}" -f $PSVersionTable.PSVersion)
    Write-Host ("  Свободно:  {0} GB" -f $report.freeGB)

    $cmd = Get-Command Get-AppLockerPolicy -ErrorAction SilentlyContinue
    $report.appLockerCmdlet = if ($cmd) { $cmd.Source } else { $null }
    if (-not $cmd) {
        Stop-With 4 'AppLocker недоступен: командлет Get-AppLockerPolicy отсутствует. Тест невозможен.'
    }
    Write-Host ("  AppLocker: {0}" -f $cmd.Source)

    $svc = Get-Service -Name AppIDSvc -ErrorAction SilentlyContinue
    if ($null -eq $svc) {
        Stop-With 4 'Служба Application Identity (AppIDSvc) отсутствует. AppLocker неприменим.'
    }
    $report.appIDSvc = "$($svc.Status)/$($svc.StartType)"
    Write-Host ("  AppIDSvc:  {0}" -f $report.appIDSvc)

    $sec = Get-Service -Name seclogon -ErrorAction SilentlyContinue
    $report.seclogon = if ($sec) { "$($sec.Status)/$($sec.StartType)" } else { 'absent' }
    Write-Host ("  seclogon:  {0} (нужен для запуска от имени другого пользователя)" -f $report.seclogon)

    try {
        $xml = Get-AppLockerPolicy -Local -Xml
        $doc = [xml]$xml
        $count = 0
        $ruleNames = @('FilePathRule', 'FileHashRule', 'FilePublisherRule')
        foreach ($c in $doc.AppLockerPolicy.RuleCollection) {
            if ($null -ne $c) { $count += @($c.ChildNodes | Where-Object { $_.NodeType -eq 'Element' -and $ruleNames -contains $_.Name }).Count }
        }
        $report.baselineRules = $count
        Write-Host ("  Правил в локальной политике сейчас: {0}" -f $count)
    } catch {
        Write-Host ("  ВНИМАНИЕ: не удалось прочитать локальную политику: {0}" -f $_.Exception.Message) -ForegroundColor Yellow
    }

    Write-Host "  Локальные пользователи:"
    Get-LocalUser | Select-Object Name, Enabled | ForEach-Object { Write-Host ("    - {0} (enabled={1})" -f $_.Name, $_.Enabled) }

    $report | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $Results 'preflight.json') -Encoding UTF8
    return $report
}

# ------------------------------------------------------------------ baseline
function Save-Baseline {
    Head 'Сохранение исходной политики'
    $xml = Get-AppLockerPolicy -Local -Xml
    Set-Content -LiteralPath $baselineXml -Value $xml -Encoding UTF8
    $hash = (Get-FileHash -LiteralPath $baselineXml -Algorithm SHA256).Hash
    Write-Host ("  сохранено: {0}" -f $baselineXml)
    Write-Host ("  SHA256:    {0}" -f $hash)
    & (Join-Path $Root 'TimeQuestAppLocker.ps1') -Action Backup -ExePath 'n/a' -UserSid 'S-1-1-0' |
        ForEach-Object { Write-Host ("  " + $_) }
}

# ------------------------------------------------------------------ confirm
function Confirm-Changes {
    if ($Force) { Write-Host '  Подтверждение пропущено (-Force).' -ForegroundColor Yellow; return $true }
    Head 'Что будет изменено'
    Write-Host '  1. Создан локальный стандартный пользователь tqchild (случайный пароль, только в этой ВМ).'
    Write-Host ('  2. Скопирован cmd.exe в {0} как тестовое приложение (доступно пользователю Users).' -f (Join-Path $env:ProgramData 'TimeQuestPoC\testapp\testapp.exe'))
    Write-Host '  3. Добавлены правила AppLocker: одно Deny для этого файла и только для tqchild,'
    Write-Host '     плюс Allow-база (Path="*" и подписанные пакетные приложения) — иначе AppLocker'
    Write-Host '     блокирует всё для всех (implicit deny).'
    Write-Host '  4. На время сценария W7 сетевой адаптер будет выключен и включён обратно.'
    Write-Host '  5. На время сценария W8 служба AppIDSvc будет остановлена и запущена обратно.'
    Write-Host '  6. Политика будет возвращена к исходной в конце (или командой -Recover).'
    Write-Host ''
    Write-Host '  Сторонние правила AppLocker не изменяются.' -ForegroundColor Green
    $answer = Read-Host '  Продолжить? Введите yes'
    return ($answer -match '^(yes|y|да|д)$')
}

# ------------------------------------------------------------------ report
function New-FinalReport {
    Head 'Итоговый отчёт'
    $all = @()
    foreach ($suffix in @('setup', 'tests', 'afterReboot', 'restore')) {
        $all += Read-Results $suffix
    }
    if ($all.Count -eq 0) { Write-Host '  Нет результатов.' -ForegroundColor Yellow; return }

    $pass = @($all | Where-Object { $_.verdict -eq 'PASS' }).Count
    $fail = @($all | Where-Object { $_.verdict -eq 'FAIL' }).Count
    $info = @($all | Where-Object { $_.verdict -eq 'INFO' }).Count
    $skip = @($all | Where-Object { $_.verdict -eq 'SKIP' -or $_.verdict -eq 'INVALID' }).Count

    $pf = if (Test-Path (Join-Path $Results 'preflight.json')) { Get-Content (Join-Path $Results 'preflight.json') -Raw | ConvertFrom-Json } else { $null }

    $lines = @()
    $lines += '# WIN-POC-010 — отчёт о фактическом поведении AppLocker'
    $lines += ''
    $lines += ("Дата: {0}" -f (Get-Date).ToString('yyyy-MM-dd HH:mm:ss'))
    if ($pf) {
        $lines += ("ОС: {0} build {1} ({2}), PS {3}" -f $pf.caption, $pf.build, $pf.architecture, $pf.psVersion)
        $lines += ("Правил в политике до теста: {0}" -f $pf.baselineRules)
    }
    # Привязка отчёта к версии кода: без неё артефакт нельзя сопоставить с харнессом.
    foreach ($scriptName in @('run-applocker-tests.ps1', 'TimeQuestAppLocker.ps1', 'Invoke-TimeQuestExpiry.ps1')) {
        $p = Join-Path $Root $scriptName
        if (Test-Path $p) { $lines += ("SHA256 {0}: {1}" -f $scriptName, (Get-FileHash -LiteralPath $p -Algorithm SHA256).Hash) }
    }
    $lines += ("Итог: PASS={0}, FAIL={1}, INFO={2}, SKIP/INVALID={3}" -f $pass, $fail, $info, $skip)
    $lines += ''
    $lines += '| ID | Сценарий | Ожидание | Факт | Вердикт |'
    $lines += '|---|---|---|---|---|'
    foreach ($r in $all) {
        $actual = ("{0}" -f $r.actual) -replace '\|', '/'
        $lines += ("| {0} | {1} | {2} | {3} | {4} |" -f $r.id, $r.scenario, $r.expected, $actual, $r.verdict)
    }
    $lines += ''
    $lines += '## Что это значит'
    $w5 = $all | Where-Object { $_.id -eq 'W5' } | Select-Object -First 1
    $w8 = $all | Where-Object { $_.id -eq 'W8' } | Select-Object -First 1
    $w10 = $all | Where-Object { $_.id -eq 'W10' } | Select-Object -First 1
    if ($w5) { $lines += ("- Уже запущенное приложение: {0} — {1}" -f $w5.verdict, $w5.actual) }
    foreach ($id in @('W12', 'W15', 'W16', 'W17')) {
        $row = $all | Where-Object { $_.id -eq $id } | Select-Object -First 1
        if ($row) { $lines += ("- {0}: {1} — {2}" -f $id, $row.verdict, $row.actual) }
    }
    if ($w8) { $lines += ("- Остановка AppIDSvc: {0} — {1}" -f $w8.verdict, $w8.actual) }
    if ($w10) { $lines += ("- Попытка отключения без прав: {0} — {1}" -f $w10.verdict, $w10.actual) }

    $file = Join-Path $Results 'REPORT.md'
    $lines -join "`r`n" | Set-Content -LiteralPath $file -Encoding UTF8
    Write-Host ("  PASS={0} FAIL={1} INFO={2}" -f $pass, $fail, $info)
    Write-Host ("  отчёт: {0}" -f $file) -ForegroundColor Green
}

# ------------------------------------------------------------------ recover
function Invoke-Recover {
    Head 'АВАРИЙНОЕ ВОССТАНОВЛЕНИЕ'
    if (-not (Test-Path $baselineXml)) {
        Stop-With 5 ("Baseline не найден: {0}. Восстановите снимок ВМ вручную." -f $baselineXml)
    }
    $sid = $null
    try {
        $sid = (New-Object System.Security.Principal.NTAccount("$env:COMPUTERNAME\tqchild")).Translate([System.Security.Principal.SecurityIdentifier]).Value
        & (Join-Path $Root 'TimeQuestAppLocker.ps1') -Action Remove -ExePath (Join-Path $env:ProgramData 'TimeQuestPoC\testapp\testapp.exe') -UserSid $sid |
            ForEach-Object { Write-Host ("  " + $_) }
    } catch {
        Write-Host ("  правило не снято автоматически: {0}" -f $_.Exception.Message) -ForegroundColor Yellow
    }

    Set-AppLockerPolicyFromXml (Get-Content -LiteralPath $baselineXml -Raw)
    Unregister-ScheduledTask -TaskName 'TQ-Expire' -Confirm:$false -ErrorAction SilentlyContinue
    if ((Get-Service AppIDSvc).Status -ne 'Running') { Start-Service AppIDSvc -ErrorAction SilentlyContinue }
    if (Test-Path $markerReboot) { Remove-Item -LiteralPath $markerReboot -Force }
    if (Test-Path $markerDirty) { Remove-Item -LiteralPath $markerDirty -Force }

    $count = 0
    foreach ($c in ([xml](Get-AppLockerPolicy -Local -Xml)).AppLockerPolicy.RuleCollection) {
        $count += @($c.ChildNodes | Where-Object { $_.NodeType -eq 'Element' }).Count
    }
    Write-Host ("  восстановлено; правил в локальной политике: {0}" -f $count) -ForegroundColor Green
    Write-Host '  Рекомендуется также откатить снимок ВМ в VMware Fusion.' -ForegroundColor Yellow
    New-FinalReport
    Stop-With 0 'Восстановление завершено.'
}

# ------------------------------------------------------------------ post-reboot
function Invoke-PostReboot {
    Head 'Продолжение после перезагрузки'
    & (Join-Path $Root 'run-applocker-tests.ps1') -Phase afterReboot
    Head 'Возврат исходной политики'
    & (Join-Path $Root 'run-applocker-tests.ps1') -Phase restore
    Remove-Item -LiteralPath $markerReboot -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath $markerDirty -Force -ErrorAction SilentlyContinue
    New-FinalReport
    Write-Host ''
    Write-Host '  Готово. Каталог результатов:' -ForegroundColor Green
    Write-Host ("  {0}" -f $Results)
}

# ================================================================== main
try {
    if ($env:OS -ne 'Windows_NT') {
        Stop-With 2 'Этот скрипт запускается внутри Windows.'
    }
    if (-not (Test-Admin)) {
        Stop-With 2 'Требуются права администратора: запустите PowerShell «от имени администратора» и повторите команду.'
    }

    if ($Recover) { Invoke-Recover }

    if (Test-Path $markerReboot) {
        Write-Host 'Обнаружен незавершённый прогон (маркер перезагрузки). Продолжаю проверку после перезагрузки.' -ForegroundColor Yellow
        Invoke-PostReboot
        Stop-With 0 'Готово.'
    }

    if (Test-Path $markerDirty) {
        Stop-With 5 ('Предыдущий прогон был прерван, политика могла остаться изменённой. Выполните: powershell -ExecutionPolicy Bypass -File "{0}" -Recover' -f $PSCommandPath)
    }

    Head 'TimeQuest — проверка AppLocker на Windows 11'
    Write-Host ("  Каталог: {0}" -f $Root)
    Write-Host ("  Результаты: {0}" -f $Results)

    $pf = Invoke-Preflight
    Save-Baseline

    if (-not (Confirm-Changes)) {
        Stop-With 3 'Отменено пользователем. Политика не изменялась.'
    }

    # ---- setup + проверка, что приложение реально запускается ДО правил
    Head 'Подготовка (тестовое приложение, пользователь, baseline)'
    & (Join-Path $Root 'run-applocker-tests.ps1') -Phase setup -ExpirySeconds $ExpirySeconds

    $setup = Read-Results 'setup'
    $w0 = $setup | Where-Object { $_.id -eq 'W0' } | Select-Object -First 1
    if (-not $w0 -or $w0.verdict -ne 'PASS') {
        Stop-With 6 ('Тестовое приложение НЕ запускается под стандартным пользователем до правил: {0}. Тест остановлен, политика не изменялась.' -f $(if ($w0) { $w0.actual } else { 'нет результата' }))
    }
    Write-Host '  W0 подтверждён: приложение запускается под стандартным пользователем.' -ForegroundColor Green

    # ---- tests
    New-Item -ItemType File -Path $markerDirty -Force | Out-Null
    Head 'Интеграционные тесты (политика изменяется)'
    & (Join-Path $Root 'run-applocker-tests.ps1') -Phase tests -ExpirySeconds $ExpirySeconds

    # ---- маркер перезагрузки
    [pscustomobject]@{
        pendingSince = (Get-Date).ToUniversalTime().ToString('o')
        expirySeconds = $ExpirySeconds
    } | ConvertTo-Json | Set-Content -LiteralPath $markerReboot -Encoding UTF8

    Head 'Требуется перезагрузка'
    Write-Host '  Правило оставлено активным, чтобы проверить его сохранение (сценарий W9).'
    Write-Host ''
    Write-Host '  Действия:' -ForegroundColor Yellow
    Write-Host '   1. Перезагрузите Windows (Пуск → Перезагрузка).'
    Write-Host '   2. После входа откройте PowerShell от администратора и выполните ту же команду:'
    Write-Host ''
    Write-Host ('   powershell -NoProfile -ExecutionPolicy Bypass -File "{0}"' -f $PSCommandPath)
    Write-Host ''
    Write-Host '  Скрипт увидит маркер, проверит W9, вернёт исходную политику и сформирует отчёт.'
    Write-Host '  Если что-то пошло не так — команда восстановления:'
    Write-Host ('   powershell -NoProfile -ExecutionPolicy Bypass -File "{0}" -Recover' -f $PSCommandPath)
    Stop-With 0 'Ожидание перезагрузки.'
}
catch {
    Write-Host ''
    Write-Host ('ОШИБКА: ' + $_.Exception.Message) -ForegroundColor Red
    Write-Host ('Строка: ' + $_.InvocationInfo.ScriptLineNumber) -ForegroundColor Red
    if (Test-Path $markerDirty) {
        Write-Host ''
        Write-Host 'Политика могла остаться изменённой. Выполните восстановление:' -ForegroundColor Yellow
        Write-Host ('  powershell -NoProfile -ExecutionPolicy Bypass -File "{0}" -Recover' -f $PSCommandPath)
    }
    try { Stop-Transcript | Out-Null } catch { }
    exit 6
}
