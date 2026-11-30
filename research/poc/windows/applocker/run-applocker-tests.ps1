# TimeQuest — WIN-POC-010: реальные интеграционные тесты AppLocker внутри гостевой Windows.
#
# Требует: запуск от администратора, AppLocker-совместимая редакция, включённая служба AppID.
# Ничего не делает без фазы: по умолчанию только печатает справку.
#
# Фазы:
#   -Phase setup        подготовка (тестовое приложение, стандартный пользователь, baseline-бэкап)
#   -Phase tests        сценарии 1-8 и 10 (без перезагрузки)
#   -Phase reboot       пометить состояние и перезагрузить
#   -Phase afterReboot  проверить сохранение политики после перезагрузки
#   -Phase restore      снять правило и вернуть исходную политику
#
# Все результаты: C:\TimeQuest\results\*.json и *.md

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('setup', 'tests', 'reboot', 'afterReboot', 'restore')]
    [string]$Phase,

    [string]$ChildUser = 'tqchild',
    [int]$ExpirySeconds = 120
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8; $OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

$root = if ($PSScriptRoot) { $PSScriptRoot } else { 'C:\TimeQuestPoC' }
# Тестовое приложение обязано быть доступно стандартному пользователю, поэтому не в профиле администратора.
$testDir = Join-Path $env:ProgramData 'TimeQuestPoC\testapp'
$resDir = Join-Path $root 'results'
$stateDir = Join-Path $resDir 'state'
$script:testExe = Join-Path $testDir 'testapp.exe'
# cmd.exe — классический Win32, в отличие от пакетного notepad.exe не завершается сразу.
$script:testArgs = '/c ping -n 600 127.0.0.1 >nul'
$script:results = @()

foreach ($d in @($root, $testDir, $resDir, $stateDir)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }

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

function Write-Step([string]$text) { Write-Host "==> $text" -ForegroundColor Cyan }

function Add-Result([string]$id, [string]$name, [string]$expected, $actual, [string]$verdict, [string]$evidence = '') {
    $script:results += [pscustomobject]@{
        id = $id; scenario = $name; expected = $expected; actual = $actual
        verdict = $verdict; evidence = $evidence; atUtc = (Get-Date).ToUniversalTime().ToString('o')
    }
    $color = if ($verdict -eq 'PASS') { 'Green' } elseif ($verdict -eq 'FAIL') { 'Red' } else { 'Yellow' }
    Write-Host ("[{0}] {1}: {2}" -f $verdict, $id, $name) -ForegroundColor $color
}

function Save-Results([string]$suffix) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $json = Join-Path $resDir ("win-poc-010-$suffix-$stamp.json")
    $md = Join-Path $resDir ("win-poc-010-$suffix-$stamp.md")
    $script:results | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $json -Encoding UTF8
    $lines = @("# WIN-POC-010 — $suffix ($stamp)", "", "| ID | Сценарий | Ожидание | Факт | Вердикт |", "|---|---|---|---|---|")
    foreach ($r in $script:results) { $lines += ("| {0} | {1} | {2} | {3} | {4} |" -f $r.id, $r.scenario, $r.expected, ($r.actual -replace '\|','/'), $r.verdict) }
    $lines -join "`r`n" | Set-Content -LiteralPath $md -Encoding UTF8
    Write-Host "results: $json"
    Write-Host "results: $md"
}

function Get-ChildCredential {
    $pwFile = Join-Path $stateDir 'child-credential.xml'
    if (Test-Path $pwFile) {
        return (Import-Clixml -LiteralPath $pwFile)
    }
    throw "Нет учётных данных $ChildUser. Сначала выполните -Phase setup."
}

function Test-LaunchAsChild([string]$exe) {
    $cred = Get-ChildCredential
    try {
        $p = Start-Process -FilePath $exe -ArgumentList $script:testArgs -WorkingDirectory $testDir -Credential $cred -PassThru -ErrorAction Stop
        Start-Sleep -Milliseconds 1500
        $alive = -not $p.HasExited
        if ($alive) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
        return [pscustomobject]@{ launched = $true; alive = $alive; error = $null }
    } catch {
        return [pscustomobject]@{ launched = $false; alive = $false; error = $_.Exception.Message }
    }
}

function Start-TestAppAsChild {
    $cred = Get-ChildCredential
    $p = Start-Process -FilePath $script:testExe -ArgumentList $script:testArgs -WorkingDirectory $testDir -Credential $cred -PassThru
    Start-Sleep -Seconds 2
    return $p
}

function Get-AppLockerEvents([datetime]$since, [int[]]$ids = @(8003, 8004)) {
    try {
        Get-WinEvent -FilterHashtable @{ LogName = 'Microsoft-Windows-AppLocker/EXE and DLL'; StartTime = $since } -ErrorAction Stop |
            Where-Object { $ids -contains $_.Id } |
            Select-Object -First 20 TimeCreated, Id, @{n = 'Msg'; e = { ($_.Message -split "`n")[0] } }
    } catch { @() }
}

function Invoke-Al {
    # Принимает плоский список вида @('-Action','Backup','-ExePath','C:\x.exe','-UserSid','S-1-...')
    # и превращает его в hashtable: сплат массивом не разбирает имена параметров.
    param([string[]]$AlArgs)
    if (($AlArgs.Count % 2) -ne 0) { throw "Invoke-Al: нечётное число аргументов: $($AlArgs -join ' ')" }
    $ht = @{}
    for ($i = 0; $i -lt $AlArgs.Count; $i += 2) {
        $key = $AlArgs[$i].TrimStart('-')
        $ht[$key] = $AlArgs[$i + 1]
    }
    & (Join-Path $PSScriptRoot 'TimeQuestAppLocker.ps1') @ht
}

# ---------------------------------------------------------------- setup
function Invoke-Setup {
    Write-Step "Параметры ОС"
    $os = Get-CimInstance Win32_OperatingSystem
    $ver = "$($os.Caption) build $($os.BuildNumber) $($os.OSArchitecture)"
    Write-Host "    $ver"
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) { throw 'Нужны права администратора.' }

    Write-Step "Служба Application Identity (AppIDSvc)"
    $svc = Get-Service AppIDSvc -ErrorAction SilentlyContinue
    if ($null -eq $svc) { throw 'Служба AppIDSvc отсутствует — AppLocker недоступен на этой редакции.' }
    if ($svc.Status -ne 'Running') { Start-Service AppIDSvc }
    Write-Host ("    AppIDSvc: {0}/{1}" -f (Get-Service AppIDSvc).Status, (Get-Service AppIDSvc).StartType)

    Write-Step "Служба Secondary Logon (seclogon) — нужна для запуска от имени другого пользователя"
    $seclogon = Get-Service seclogon -ErrorAction SilentlyContinue
    if ($null -eq $seclogon) { throw 'Служба seclogon отсутствует — запуск от имени второго пользователя невозможен.' }
    if ($seclogon.Status -ne 'Running') { Start-Service seclogon }
    Write-Host ("    seclogon: {0}" -f (Get-Service seclogon).Status)

    Write-Step "Журналы AppLocker (необязательно)"
    foreach ($ch in @('Microsoft-Windows-AppLocker/EXE and DLL', 'Microsoft-Windows-AppLocker/MSI and Script')) {
        try {
            & wevtutil.exe sl $ch /e:true 2>$null
            if ($LASTEXITCODE -eq 0) { Write-Host ("    включён: {0}" -f $ch) }
        } catch {
            Write-Host ("    не включён ({0}): {1}" -f $ch, $_.Exception.Message) -ForegroundColor Yellow
        }
    }

    Write-Step "Тестовое приложение (копия cmd.exe с уникальным путём и доступом для Users)"
    Copy-Item -LiteralPath "$env:SystemRoot\System32\cmd.exe" -Destination $script:testExe -Force
    # S-1-5-32-545 = Users; даём чтение/запуск, иначе ребёнок не сможет даже попытаться запустить файл.
    & icacls.exe $testDir /grant '*S-1-5-32-545:(OI)(CI)RX' /T /C | Out-Null
    Write-Host "    $($script:testExe)"

    Write-Step "Стандартный пользователь $ChildUser"
    $existing = Get-LocalUser -Name $ChildUser -ErrorAction SilentlyContinue
    if ($null -eq $existing) {
        $plain = 'Tq-' + ([guid]::NewGuid().ToString('N').Substring(0, 12)) + '!9'
        $secure = ConvertTo-SecureString $plain -AsPlainText -Force
        New-LocalUser -Name $ChildUser -Password $secure -PasswordNeverExpires -Description 'TimeQuest PoC standard user' | Out-Null
        Add-LocalGroupMember -Group 'Users' -Member $ChildUser
        Write-Host "    создан"
    } else {
        # Пароль неизвестен — сбрасываем детерминированно для PoC.
        $plain = 'Tq-' + ([guid]::NewGuid().ToString('N').Substring(0, 12)) + '!9'
        $secure = ConvertTo-SecureString $plain -AsPlainText -Force
        Set-LocalUser -Name $ChildUser -Password $secure
        Write-Host "    существовал, пароль сброшен для PoC"
    }
    $cred = New-Object System.Management.Automation.PSCredential($ChildUser, $secure)
    $cred | Export-Clixml -LiteralPath (Join-Path $stateDir 'child-credential.xml')
    "$ChildUser / $plain" | Set-Content -LiteralPath (Join-Path $resDir 'guest-credentials.txt') -Encoding UTF8

    $groups = (Get-LocalGroup | Where-Object { (Get-LocalGroupMember $_ -ErrorAction SilentlyContinue).Name -contains "$env:COMPUTERNAME\$ChildUser" } | Select-Object -ExpandProperty Name) -join ','
    Write-Host "    группы: $groups"

    Write-Step "Baseline: исходная политика"
    Invoke-Al @('-Action', 'Backup', '-ExePath', $script:testExe, '-UserSid', 'S-1-1-0') | ForEach-Object { Write-Host "    $_" }

    Write-Step "Действующая политика (Local vs Effective)"
    $localXml = Get-AppLockerPolicy -Local -Xml
    $localXml | Set-Content -LiteralPath (Join-Path $resDir 'local-policy-before.xml') -Encoding UTF8
    $effXml2 = $null
    try { $effXml2 = Get-AppLockerPolicy -Effective -Xml } catch { Write-Host "    Effective недоступна: $($_.Exception.Message)" -ForegroundColor Yellow }
    if ($effXml2) {
        $effXml2 | Set-Content -LiteralPath (Join-Path $resDir 'effective-policy-before.xml') -Encoding UTF8
        $lc = 0; foreach ($c in ([xml]$localXml).AppLockerPolicy.RuleCollection) { $lc += @($c.ChildNodes | Where-Object { $_.NodeType -eq 'Element' }).Count }
        $ec = 0; foreach ($c in ([xml]$effXml2).AppLockerPolicy.RuleCollection) { $ec += @($c.ChildNodes | Where-Object { $_.NodeType -eq 'Element' }).Count }
        Write-Host ("    правил: Local={0}, Effective={1}" -f $lc, $ec)
        if ($ec -gt $lc) { Write-Host '    ВНИМАНИЕ: есть правила из GPO/MDM; они тоже влияют на запуск.' -ForegroundColor Yellow }
    }
    $baseline = Join-Path $stateDir 'baseline-policy.xml'
    (Get-AppLockerPolicy -Local -Xml) | Set-Content -LiteralPath $baseline -Encoding UTF8
    $counts = ([xml](Get-Content -LiteralPath $baseline -Raw)).AppLockerPolicy.RuleCollection | ForEach-Object { "$($_.Type)=$(@($_.ChildNodes | Where-Object {$_.NodeType -eq 'Element'}).Count)" }
    Write-Host ("    baseline rules: {0}" -f ($counts -join ' '))

    Write-Step "Проверка, что приложение запускается ДО правил"
    $r = Test-LaunchAsChild $script:testExe
    $ok0 = ($r.launched -and $r.alive)
    Add-Result 'W0' 'Базовая линия: приложение запускается без правил' 'launched=true, alive=true' ("launched=$($r.launched) alive=$($r.alive) err=$($r.error)") $(if ($ok0) { 'PASS' } else { 'FAIL' })
    Save-Results 'setup'
}

# ---------------------------------------------------------------- tests
function Invoke-Tests {
    $sid = (New-Object System.Security.Principal.NTAccount("$env:COMPUTERNAME\$ChildUser")).Translate([System.Security.Principal.SecurityIdentifier]).Value
    Write-Host "    SID ребёнка: $sid"

    $baseline = Join-Path $stateDir 'baseline-policy.xml'
    $baselineCount = @(([xml](Get-Content -LiteralPath $baseline -Raw)).AppLockerPolicy.RuleCollection | ForEach-Object { @($_.ChildNodes | Where-Object {$_.NodeType -eq 'Element'}).Count } | Measure-Object -Sum).Sum

    # --- W1: блокировка
    Write-Step 'W1: блокировка конкретного приложения'
    $t0 = Get-Date
    Invoke-Al @('-Action', 'Apply', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null
    Start-Sleep -Seconds 2
    $effXml = Get-AppLockerPolicy -Local -Xml
    $effXml | Set-Content -LiteralPath (Join-Path $resDir 'effective-policy-after-apply.xml') -Encoding UTF8
    $ruleLine = ([regex]::Match($effXml, '<FilePathRule[^>]*>')).Value
    $r = Test-LaunchAsChild $script:testExe
    $events = Get-AppLockerEvents $t0
    $eventIds = ($events | ForEach-Object { $_.Id }) -join ','
    $msgBlocked = ($r.error -match 'blocked|заблокирован|group policy|0x800704ec|отказано|denied')
    # Успех = приложение реально не запустилось И есть подтверждение причины (событие или текст ошибки).
    $didNotRun = (-not $r.launched) -or (-not $r.alive)
    $blocked = $didNotRun -and ($msgBlocked -or ($eventIds -match '8004'))
    Add-Result 'W1' 'Блокировка приложения для пользователя' 'launch denied + event 8004 или текст блокировки' ("launched=$($r.launched) alive=$($r.alive) err=$($r.error); events=$eventIds; rule=$ruleLine") $(if ($blocked) { 'PASS' } else { 'FAIL' })

    # --- W2: родитель (админ) не затронут
    Write-Step 'W2: правило не действует на администратора'
    try {
        $p = Start-Process -FilePath $script:testExe -ArgumentList $script:testArgs -WorkingDirectory $testDir -PassThru
        Start-Sleep -Seconds 1
        $alive = -not $p.HasExited
        if ($alive) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
        Add-Result 'W2' 'Администратор может запускать то же приложение' 'launched=true' "admin=$([Security.Principal.WindowsIdentity]::GetCurrent().Name) childSid=$sid alive=$alive rule=$ruleLine" $(if ($alive) { 'PASS' } else { 'FAIL' })
    } catch {
        Add-Result 'W2' 'Администратор может запускать то же приложение' 'launched=true' "admin=$([Security.Principal.WindowsIdentity]::GetCurrent().Name) childSid=$sid err=$($_.Exception.Message) rule=$ruleLine" 'FAIL'
    }

    # --- W6: сторонние правила
    Write-Step 'W6: сторонние правила сохранены'
    $nowCount = @(([xml](Get-AppLockerPolicy -Local -Xml)).AppLockerPolicy.RuleCollection | ForEach-Object { @($_.ChildNodes | Where-Object {$_.NodeType -eq 'Element'}).Count } | Measure-Object -Sum).Sum
    Add-Result 'W6' 'Число правил = baseline + 1' "$($baselineCount + 1)" "actual=$nowCount" $(if ($nowCount -eq $baselineCount + 1) { 'PASS' } else { 'FAIL' })

    # --- W3: снятие ограничения
    Write-Step 'W3: временное снятие ограничения'
    Invoke-Al @('-Action', 'Remove', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null
    Start-Sleep -Seconds 2
    $r = Test-LaunchAsChild $script:testExe
    Add-Result 'W3' 'После Remove приложение снова запускается' 'launched=true' "launched=$($r.launched) alive=$($r.alive)" $(if ($r.launched -and $r.alive) { 'PASS' } else { 'FAIL' })

    # --- W4: автовосстановление по таймеру
    Write-Step "W4: автовосстановление через $ExpirySeconds с"
    $t0 = Get-Date
    Invoke-Al @('-Action', 'Apply', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ("-NoProfile -ExecutionPolicy Bypass -File `"{0}`" -Action Remove -ExePath `"{1}`" -UserSid `"{2}`"" -f (Join-Path $PSScriptRoot 'TimeQuestAppLocker.ps1'), $script:testExe, $sid)
    $trigger = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddSeconds($ExpirySeconds))
    $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    Register-ScheduledTask -TaskName 'TQ-Expire' -Action $action -Trigger $trigger -Principal $principal -Force | Out-Null
    Write-Host "    ожидание $ExpirySeconds с..."
    Start-Sleep -Seconds ($ExpirySeconds + 10)
    $r = Test-LaunchAsChild $script:testExe
    Add-Result 'W4' 'По таймеру ограничение снимается' 'launched=true after expiry' "launched=$($r.launched) alive=$($r.alive)" $(if ($r.launched -and $r.alive) { 'PASS' } else { 'FAIL' }) 'scheduled task TQ-Expire'

    # --- W5: уже запущенное приложение при возврате ограничения
    Write-Step 'W5: приложение, запущенное до возврата запрета'
    $p = Start-TestAppAsChild
    $runningBefore = -not $p.HasExited
    Invoke-Al @('-Action', 'Apply', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null
    Start-Sleep -Seconds 3
    $proc = Get-Process -Id $p.Id -ErrorAction SilentlyContinue
    $stillRunning = ($null -ne $proc) -and (-not $proc.HasExited)
    $second = Test-LaunchAsChild $script:testExe
    if ($stillRunning) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
    Add-Result 'W5' 'Уже запущенный процесс не завершается; новый запуск блокируется' 'old alive=true, new launched=false' "oldBefore=$runningBefore oldStillRunning=$stillRunning newLaunched=$($second.launched)" $(if ($stillRunning -and -not $second.launched) { 'PASS' } else { 'FAIL' }) 'AppLocker не завершает процессы'

    # --- W7: офлайн
    Write-Step 'W7: работа без сети'
    $adapter = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up' | Select-Object -First 1
    if ($null -eq $adapter) { $adapter = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up' | Select-Object -First 1 }
    $adapterName = if ($adapter) { $adapter.Name } else { $null }
    try {
        if (-not $adapterName) { throw 'нет активного сетевого адаптера для отключения' }
        Disable-NetAdapter -Name $adapterName -Confirm:$false
        Start-Sleep -Seconds 2
        $r = Test-LaunchAsChild $script:testExe
        Add-Result 'W7' 'Запрет действует без сети' 'launched=false' "launched=$($r.launched) err=$($r.error)" $(if (-not $r.launched) { 'PASS' } else { 'FAIL' }) "adapter=$adapterName disabled"
    } finally {
        Enable-NetAdapter -Name $adapterName -Confirm:$false -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 3
    }

    # --- W8: остановка службы AppIDSvc
    Write-Step 'W8: остановка службы Application Identity'
    Invoke-Al @('-Action', 'Remove', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null
    Invoke-Al @('-Action', 'Apply', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null
    Start-Sleep -Seconds 2
    $before = Test-LaunchAsChild $script:testExe
    $afterStop = $null
    $afterRestart = $null
    try {
        Stop-Service AppIDSvc -Force
        Start-Sleep -Seconds 2
        $afterStop = Test-LaunchAsChild $script:testExe
    } finally {
        if ((Get-Service AppIDSvc).Status -ne 'Running') { Start-Service AppIDSvc }
        Start-Sleep -Seconds 2
        $afterRestart = Test-LaunchAsChild $script:testExe
    }
    Add-Result 'W8' 'Остановка AppIDSvc администратором снимает запрет (обход)' 'enforcement depends on service' "blockedBefore=$(-not $before.launched) launchedWhileStopped=$($afterStop.launched) blockedAfterRestart=$(-not $afterRestart.launched)" 'INFO' 'проверка границы: служба — точка отказа'

    # --- W10: попытка стандартного пользователя отключить механизм
    Write-Step 'W10: пользователь без прав пытается отключить контроль'
    $cred = Get-ChildCredential
    $psChild = @'
$lines = @()
try { Stop-Service AppIDSvc -Force -ErrorAction Stop; $lines += 'STOPPED' } catch { $lines += "DENIED: $($_.Exception.Message)" }
$empty = Join-Path $env:TEMP 'tq-empty-policy.xml'
'<AppLockerPolicy Version="1"></AppLockerPolicy>' | Set-Content -LiteralPath $empty -Encoding UTF8
try { Set-AppLockerPolicy -Xml $empty -ErrorAction Stop; $lines += 'POLICY_CHANGED' } catch { $lines += "DENIED2: $($_.Exception.Message)" }
try { Unregister-ScheduledTask -TaskName 'TQ-Expire' -Confirm:$false -ErrorAction Stop; $lines += 'TASK_REMOVED' } catch { $lines += "DENIED3: $($_.Exception.Message)" }
$lines | Out-File -FilePath (Join-Path $env:TEMP 'tq-w10.txt') -Encoding UTF8
'@
    $tmp = Join-Path $stateDir 'child-attempt.ps1'
    $psChild | Set-Content -LiteralPath $tmp -Encoding UTF8
    # Читаем из профиля ребёнка (гарантированно доступен на запись), запасной путь — Public.
    $outFile = Join-Path $env:SystemDrive ("Users\{0}\AppData\Local\Temp\tq-w10.txt" -f $ChildUser)
    Remove-Item -LiteralPath $outFile -Force -ErrorAction SilentlyContinue
    Remove-Item -LiteralPath (Join-Path $env:PUBLIC 'tq-w10.txt') -Force -ErrorAction SilentlyContinue
    try {
        Start-Process -FilePath 'powershell.exe' -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$tmp`"" -WorkingDirectory $testDir -Credential $cred -Wait -WindowStyle Hidden
    } catch { "launch error: $($_.Exception.Message)" | Set-Content -LiteralPath $outFile -Encoding UTF8 }
    if (-not (Test-Path $outFile)) {
        $alt = Join-Path $env:PUBLIC 'tq-w10.txt'
        if (Test-Path $alt) { $outFile = $alt }
    }
    $text = if (Test-Path $outFile) { Get-Content -LiteralPath $outFile -Raw } else { 'no output' }
    Copy-Item -LiteralPath $outFile -Destination (Join-Path $resDir 'w10-child-attempt.txt') -Force -ErrorAction SilentlyContinue
    $denied = ($text -match 'DENIED') -and ($text -notmatch 'STOPPED|POLICY_CHANGED|TASK_REMOVED')
    $flat = (($text -replace "`r?`n", ' ').Trim())
if ($flat.Length -gt 400) { $flat = $flat.Substring(0, 400) }
    Add-Result 'W10' 'Стандартный пользователь не может отключить службу/политику/задачу' 'all DENIED' $flat $(if ($denied) { 'PASS' } else { 'FAIL' })

    # --- готовность к перезагрузке
    Invoke-Al @('-Action', 'Apply', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null
    'applied-before-reboot' | Set-Content -LiteralPath (Join-Path $stateDir 'reboot-marker.txt')
    Save-Results 'tests'
}

# ---------------------------------------------------------------- reboot
function Invoke-Reboot {
    Write-Step 'Пометка состояния и перезагрузка'
    'pending-verify' | Set-Content -LiteralPath (Join-Path $stateDir 'after-reboot-pending.txt')
    Restart-Computer -Force
}

# ---------------------------------------------------------------- after reboot
function Invoke-AfterReboot {
    $sid = (New-Object System.Security.Principal.NTAccount("$env:COMPUTERNAME\$ChildUser")).Translate([System.Security.Principal.SecurityIdentifier]).Value
    Write-Step 'Проверка после перезагрузки'
    $svc = Get-Service AppIDSvc
    if ($svc.Status -ne 'Running') {
        Write-Host '    AppIDSvc не запущена после перезагрузки — запускаю (Manual/trigger-start)'
        Start-Service AppIDSvc -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 5
        $svc = Get-Service AppIDSvc
    }
    $r = Test-LaunchAsChild $script:testExe
    Add-Result 'W9' 'Правило и запрет сохраняются после перезагрузки' 'launched=false' "AppIDSvc=$($svc.Status) launched=$($r.launched)" $(if (-not $r.launched) { 'PASS' } else { 'FAIL' }) 'reboot while rule active'
    Remove-Item -LiteralPath (Join-Path $stateDir 'after-reboot-pending.txt') -ErrorAction SilentlyContinue
    Save-Results 'afterReboot'
}

# ---------------------------------------------------------------- restore
function Invoke-Restore {
    $sid = (New-Object System.Security.Principal.NTAccount("$env:COMPUTERNAME\$ChildUser")).Translate([System.Security.Principal.SecurityIdentifier]).Value
    Write-Step 'Снятие правила TimeQuest'
    Invoke-Al @('-Action', 'Remove', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null

    Write-Step 'Восстановление исходной политики из baseline'
    $baseline = Join-Path $stateDir 'baseline-policy.xml'
    if (Test-Path $baseline) {
        Set-AppLockerPolicyFromXml (Get-Content -LiteralPath $baseline -Raw)
    } else {
        Write-Host '    baseline отсутствует, пропуск' -ForegroundColor Yellow
    }

    $after = @(([xml](Get-AppLockerPolicy -Local -Xml)).AppLockerPolicy.RuleCollection | ForEach-Object { @($_.ChildNodes | Where-Object {$_.NodeType -eq 'Element'}).Count } | Measure-Object -Sum).Sum
    $baselineCount = @(([xml](Get-Content -LiteralPath $baseline -Raw)).AppLockerPolicy.RuleCollection | ForEach-Object { @($_.ChildNodes | Where-Object {$_.NodeType -eq 'Element'}).Count } | Measure-Object -Sum).Sum
    Add-Result 'W11' 'Исходная политика восстановлена' "rules=$baselineCount" "rules=$after" $(if ($after -eq $baselineCount) { 'PASS' } else { 'FAIL' })

    Unregister-ScheduledTask -TaskName 'TQ-Expire' -Confirm:$false -ErrorAction SilentlyContinue
    $r = Test-LaunchAsChild $script:testExe
    Add-Result 'W11b' 'Приложение снова запускается после отката' 'launched=true' "launched=$($r.launched)" $(if ($r.launched) { 'PASS' } else { 'FAIL' })
    Save-Results 'restore'
}

switch ($Phase) {
    'setup'       { Invoke-Setup }
    'tests'       { Invoke-Tests }
    'reboot'      { Invoke-Reboot }
    'afterReboot' { Invoke-AfterReboot }
    'restore'     { Invoke-Restore }
}
