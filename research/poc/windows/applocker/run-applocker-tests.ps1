# TimeQuest — WIN-POC-010: интеграционные тесты AppLocker внутри гостевой Windows.
#
# Требует: запуск от администратора, AppLocker-совместимая редакция, служба AppID.
# Ничего не делает без фазы: по умолчанию только печатает справку.
#
# Фазы:
#   -Phase setup        подготовка (тестовые приложения, стандартный пользователь, baseline)
#   -Phase tests        сценарии W1..W18 (без перезагрузки)
#   -Phase reboot       пометить состояние и перезагрузить
#   -Phase afterReboot  проверить сохранение политики после перезагрузки
#   -Phase restore      снять правило и вернуть исходную политику
#
# Изменения после прогона 1 (независимое ревью):
#   * Apply ставит не только Deny, но и Allow-базу: AppLocker — allowlist с implicit deny,
#     поэтому одно Deny-правило блокировало ВСЁ для ВСЕХ (это и был FAIL в W2).
#   * добавлены проверки, которых не было: учебное приложение под запретом (W12),
#     решение политики по пользователям (W18), обход копированием (W14),
#     автовозврат запрета по таймеру (W15), закрытие уже запущенного приложения (W16),
#     изоляция от чужих процессов (W17).
#   * W5 больше не считается PASS: это фиксация ограничения платформы (INFO).
#   * W8 проверяет фактическое состояние службы, иначе вердикт INVALID.
#
# Все результаты: <каталог скрипта>\results\*.json и *.md

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('setup', 'tests', 'reboot', 'afterReboot', 'restore')]
    [string]$Phase,

    [string]$ChildUser = 'tqchild',
    [int]$ExpirySeconds = 120,
    [int]$GraceSeconds = 20
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8; $OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

$root = if ($PSScriptRoot) { $PSScriptRoot } else { 'C:\TimeQuestPoC' }
# Тестовые приложения обязаны быть доступны стандартному пользователю, поэтому не в профиле администратора.
$testDir = Join-Path $env:ProgramData 'TimeQuestPoC\testapp'
$childWork = Join-Path $env:ProgramData 'TimeQuestPoC\childwork'
$resDir = Join-Path $root 'results'
$stateDir = Join-Path $resDir 'state'
$script:testExe = Join-Path $testDir 'testapp.exe'
$script:eduExe = Join-Path $testDir 'eduapp.exe'
$script:guiExe = Join-Path $testDir 'guiapp.exe'
$script:copyExe = Join-Path $testDir 'testapp-copy.exe'
# cmd.exe — классический Win32, в отличие от пакетного notepad.exe не завершается сразу.
$script:testArgs = '/c ping -n 600 127.0.0.1 >nul'
$script:results = @()

foreach ($d in @($root, $testDir, $childWork, $resDir, $stateDir)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }

function Set-AppLockerPolicyFromXml([string]$xml) {
    # ВАЖНО: параметр -Xml у Set-AppLockerPolicy принимает ПУТЬ к файлу, а не строку XML.
    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("tq-policy-{0}.xml" -f ([guid]::NewGuid().ToString('N')))
    try {
        [System.IO.File]::WriteAllText($tmp, $xml, (New-Object System.Text.UTF8Encoding($false)))
        Set-AppLockerPolicy -Xml $tmp -ErrorAction Stop
    } finally {
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    }
}

function Write-Step([string]$text) { Write-Host "==> $text" -ForegroundColor Cyan }

function Add-Result([string]$id, [string]$name, [string]$expected, $actual, [string]$verdict, [string]$evidence = '') {
    $script:results += [pscustomobject]@{
        id = $id; scenario = $name; expected = $expected; actual = "$actual"
        verdict = $verdict; evidence = $evidence; atUtc = (Get-Date).ToUniversalTime().ToString('o')
    }
    $color = if ($verdict -eq 'PASS') { 'Green' } elseif ($verdict -eq 'FAIL') { 'Red' } else { 'Yellow' }
    Write-Host (("[{0}] {1}: {2} — {3}") -f $verdict, $id, $name, $actual) -ForegroundColor $color
}

function Save-Results([string]$suffix) {
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $json = Join-Path $resDir ("win-poc-010-$suffix-$stamp.json")
    $md = Join-Path $resDir ("win-poc-010-$suffix-$stamp.md")
    @($script:results) | ConvertTo-Json -Depth 4 | Set-Content -LiteralPath $json -Encoding UTF8
    $lines = @("# WIN-POC-010 — $suffix ($stamp)", "", "| ID | Сценарий | Ожидание | Факт | Вердикт |", "|---|---|---|---|---|")
    foreach ($r in $script:results) { $lines += ("| {0} | {1} | {2} | {3} | {4} |" -f $r.id, $r.scenario, $r.expected, ($r.actual -replace '\|', '/'), $r.verdict) }
    $lines -join "`r`n" | Set-Content -LiteralPath $md -Encoding UTF8
    Write-Host "results: $json"
    Write-Host "results: $md"
}

function Get-ChildSid {
    return (New-Object System.Security.Principal.NTAccount("$env:COMPUTERNAME\$ChildUser")).Translate([System.Security.Principal.SecurityIdentifier]).Value
}

function Get-ChildCredential {
    $pwFile = Join-Path $stateDir 'child-credential.xml'
    if (Test-Path $pwFile) { return (Import-Clixml -LiteralPath $pwFile) }
    throw "Нет учётных данных $ChildUser. Сначала выполните -Phase setup."
}

function Invoke-Al {
    # Принимает плоский список вида @('-Action','Apply','-ExePath','C:\x.exe','-UserSid','S-1-...')
    param([string[]]$AlArgs)
    if (($AlArgs.Count % 2) -ne 0) { throw "Invoke-Al: нечётное число аргументов: $($AlArgs -join ' ')" }
    $ht = @{}
    for ($i = 0; $i -lt $AlArgs.Count; $i += 2) {
        $key = $AlArgs[$i].TrimStart('-')
        $ht[$key] = $AlArgs[$i + 1]
    }
    & (Join-Path $PSScriptRoot 'TimeQuestAppLocker.ps1') @ht
}

function Test-LaunchAsChild([string]$exe, [string]$argsOverride = $null) {
    $cred = Get-ChildCredential
    $argList = if ($null -ne $argsOverride) { $argsOverride } else { $script:testArgs }
    try {
        $p = Start-Process -FilePath $exe -ArgumentList $argList -WorkingDirectory $testDir -Credential $cred -PassThru -ErrorAction Stop
        Start-Sleep -Milliseconds 1500
        $alive = -not $p.HasExited
        if ($alive) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
        return [pscustomobject]@{ launched = $true; alive = $alive; error = $null; pid = $p.Id }
    } catch {
        return [pscustomobject]@{ launched = $false; alive = $false; error = $_.Exception.Message; pid = $null }
    }
}

function Start-TestAppAsChild([string]$exe = $null, [string]$argsOverride = $null) {
    $cred = Get-ChildCredential
    $target = if ($exe) { $exe } else { $script:testExe }
    $argList = if ($null -ne $argsOverride) { $argsOverride } else { $script:testArgs }
    $p = Start-Process -FilePath $target -ArgumentList $argList -WorkingDirectory $testDir -Credential $cred -PassThru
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

function Get-RuleCount([xml]$doc) {
    $sum = 0
    $ruleNames = @('FilePathRule', 'FileHashRule', 'FilePublisherRule')
    foreach ($c in $doc.AppLockerPolicy.RuleCollection) {
        if ($null -eq $c) { continue }
        # Считать только правила: RuleCollectionExtensions — не правило.
        $sum += @($c.ChildNodes | Where-Object { $_.NodeType -eq 'Element' -and $ruleNames -contains $_.Name }).Count
    }
    return $sum
}

function Get-OtherRulesFingerprint([xml]$doc, [string[]]$excludeIds) {
    # Сравниваем не только количество, но и содержимое чужих правил.
    $parts = @()
    foreach ($n in @($doc.SelectNodes('//*[@Id]'))) {
        $id = $n.GetAttribute('Id')
        if ($excludeIds -contains $id) { continue }
        $parts += $n.OuterXml
    }
    $joined = ($parts | Sort-Object) -join "`n"
    $sha = [System.Security.Cryptography.SHA256]::Create()
    $hash = $sha.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($joined))
    return ([BitConverter]::ToString($hash) -replace '-', '')
}

function Get-OurRuleIds([string]$sid) {
    $ids = @()
    # GUID-схема должна совпадать с TimeQuestAppLocker.ps1; вычисляем здесь независимо.
    $md5 = [System.Security.Cryptography.MD5]::Create()
    $seeds = @("timequest|$script:testExe|$sid", 'timequest|baseline-exe|S-1-1-0', 'timequest|baseline-appx|S-1-1-0')
    foreach ($s in $seeds) { $ids += ([guid]::new($md5.ComputeHash([System.Text.Encoding]::UTF8.GetBytes($s.ToLowerInvariant())))).ToString() }
    return $ids
}

function Compile-GuiApp {
    # GUI-приложение с несохранёнными данными: закрытие вызывает диалог сохранения.
    if (Test-Path -LiteralPath $script:guiExe) { return $true }
    $code = @'
using System;
using System.Drawing;
using System.Windows.Forms;

public class TqGui : Form
{
    private TextBox box;
    public TqGui()
    {
        Text = "TimeQuest test app (unsaved work)";
        Width = 520; Height = 260;
        box = new TextBox();
        box.Multiline = true;
        box.Dock = DockStyle.Fill;
        box.Text = "unsaved work: closing this window must ask to save";
        Controls.Add(box);
    }
    protected override void OnFormClosing(FormClosingEventArgs e)
    {
        var r = MessageBox.Show("Save changes before closing?", "TimeQuest test app",
                                MessageBoxButtons.YesNoCancel);
        if (r == DialogResult.Cancel) { e.Cancel = true; }
        base.OnFormClosing(e);
    }
    [STAThread]
    public static void Main() { Application.Run(new TqGui()); }
}
'@
    try {
        Add-Type -TypeDefinition $code -OutputAssembly $script:guiExe -ReferencedAssemblies @('System.Windows.Forms', 'System.Drawing') -ErrorAction Stop
        return $true
    } catch {
        Write-Host ("    guiapp не собран: {0}" -f $_.Exception.Message) -ForegroundColor Yellow
        return $false
    }
}

# ---------------------------------------------------------------- setup
function Invoke-Setup {
    Write-Step "Параметры ОС"
    $os = Get-CimInstance Win32_OperatingSystem
    Write-Host ("    {0} build {1} {2}" -f $os.Caption, $os.BuildNumber, $os.OSArchitecture)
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

    Write-Step "Тестовые приложения (копии cmd.exe + GUI с несохранёнными данными)"
    Copy-Item -LiteralPath "$env:SystemRoot\System32\cmd.exe" -Destination $script:testExe -Force
    Copy-Item -LiteralPath "$env:SystemRoot\System32\cmd.exe" -Destination $script:eduExe -Force
    $guiOk = Compile-GuiApp
    & icacls.exe $testDir /grant '*S-1-5-32-545:(OI)(CI)RX' /T /C | Out-Null
    & icacls.exe $childWork /grant '*S-1-5-32-545:(OI)(CI)M' /T /C | Out-Null
    Write-Host "    $($script:testExe) (развлечение)"
    Write-Host "    $($script:eduExe) (учебное приложение, не должно блокироваться)"
    Write-Host ("    gui: {0}" -f $(if ($guiOk) { $script:guiExe } else { 'НЕ СОБРАН' }))

    Write-Step "Стандартный пользователь $ChildUser"
    $existing = Get-LocalUser -Name $ChildUser -ErrorAction SilentlyContinue
    $plain = 'Tq-' + ([guid]::NewGuid().ToString('N').Substring(0, 12)) + '!9'
    $secure = ConvertTo-SecureString $plain -AsPlainText -Force
    if ($null -eq $existing) {
        New-LocalUser -Name $ChildUser -Password $secure -PasswordNeverExpires -Description 'TimeQuest PoC standard user' | Out-Null
        Add-LocalGroupMember -Group 'Users' -Member $ChildUser
        Write-Host "    создан"
    } else {
        # Пароль неизвестен — сбрасываем для PoC.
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
    $localXml = Get-AppLockerPolicy -Local -Xml
    $localXml | Set-Content -LiteralPath (Join-Path $resDir 'local-policy-before.xml') -Encoding UTF8
    try {
        $effXml = Get-AppLockerPolicy -Effective -Xml
        $effXml | Set-Content -LiteralPath (Join-Path $resDir 'effective-policy-before.xml') -Encoding UTF8
        Write-Host ("    правил: Local={0}, Effective={1}" -f (Get-RuleCount ([xml]$localXml)), (Get-RuleCount ([xml]$effXml)))
    } catch {
        Write-Host ("    Effective недоступна: {0}" -f $_.Exception.Message) -ForegroundColor Yellow
    }
    $baseline = Join-Path $stateDir 'baseline-policy.xml'
    $localXml | Set-Content -LiteralPath $baseline -Encoding UTF8
    $localXml | Set-Content -LiteralPath (Join-Path $resDir 'baseline-policy.xml') -Encoding UTF8

    Write-Step "Источники политики (объясняют блокировки вне AppLocker)"
    $src = @()
    $src += "AppLocker local rules: $(Get-RuleCount ([xml]$localXml))"
    try { $src += "AppLocker effective rules: $(Get-RuleCount ([xml](Get-AppLockerPolicy -Effective -Xml)))" } catch { $src += 'AppLocker effective: unavailable' }
    $srp = Get-ItemProperty -Path 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\Safer\CodeIdentifiers' -ErrorAction SilentlyContinue
    if ($srp) { $src += ("SRP key: DefaultLevel={0} TransparentEnabled={1}" -f $srp.DefaultLevel, $srp.TransparentEnabled) } else { $src += 'SRP: no policy key' }
    try {
        $dg = Get-CimInstance -Namespace 'root\Microsoft\Windows\DeviceGuard' -ClassName Win32_DeviceGuard -ErrorAction Stop
        $src += ("DeviceGuard: enforcementStatus={0} servicesRunning={1}" -f $dg.CodeIntegrityPolicyEnforcementStatus, (($dg.SecurityServicesRunning) -join ','))
    } catch { $src += 'DeviceGuard: unavailable' }
    $svcNow = Get-Service AppIDSvc
    $src += ("AppIDSvc: {0}/{1}" -f $svcNow.Status, $svcNow.StartType)
    $src | Set-Content -LiteralPath (Join-Path $resDir 'policy-sources.txt') -Encoding UTF8
    $src | ForEach-Object { Write-Host "    $_" }

    Write-Step "Проверка, что приложения запускаются ДО правил"
    $rApp = Test-LaunchAsChild $script:testExe
    $rEdu = Test-LaunchAsChild $script:eduExe
    $rGui = Test-LaunchAsChild $script:guiExe
    $rAdmin = $false
    try {
        $pa = Start-Process -FilePath $script:testExe -ArgumentList $script:testArgs -WorkingDirectory $testDir -PassThru
        Start-Sleep -Seconds 1
        $rAdmin = -not $pa.HasExited
        if ($rAdmin) { Stop-Process -Id $pa.Id -Force -ErrorAction SilentlyContinue }
    } catch { }
    $ok0 = ($rApp.launched -and $rApp.alive) -and ($rEdu.launched -and $rEdu.alive)
    Add-Result 'W0' 'Базовая линия: приложения запускаются без правил' 'child app+edu launched=true' `
        ("app={0}/{1} edu={2}/{3} gui={4}/{5} admin={6}" -f $rApp.launched, $rApp.alive, $rEdu.launched, $rEdu.alive, $rGui.launched, $rGui.alive, $rAdmin) `
        $(if ($ok0) { 'PASS' } else { 'FAIL' }) 'gui проверяется только на старт (аргументы игнорируются)'
    Save-Results 'setup'
}

# ---------------------------------------------------------------- tests
function Invoke-Tests {
    $sid = Get-ChildSid
    Write-Host "    SID ребёнка: $sid"
    $ourIds = Get-OurRuleIds $sid

    $baseline = Join-Path $stateDir 'baseline-policy.xml'
    $baseDoc = [xml](Get-Content -LiteralPath $baseline -Raw)
    $baselineFingerprint = Get-OtherRulesFingerprint $baseDoc @()
    $baselineCount = Get-RuleCount $baseDoc

    # --- W1: блокировка
    Write-Step 'W1: блокировка конкретного приложения для ребёнка'
    $t0 = Get-Date
    Invoke-Al @('-Action', 'Apply', '-ExePath', $script:testExe, '-UserSid', $sid) | ForEach-Object { Write-Host "    $_" }
    Start-Sleep -Seconds 2
    $policyAfter = Get-AppLockerPolicy -Local -Xml
    $policyAfter | Set-Content -LiteralPath (Join-Path $resDir 'local-policy-after-apply.xml') -Encoding UTF8
    $status = Invoke-Al @('-Action', 'Status', '-ExePath', $script:testExe, '-UserSid', $sid)
    $status | Set-Content -LiteralPath (Join-Path $resDir 'status-after-apply.txt') -Encoding UTF8
    $ruleLine = (($policyAfter -split "`n") | Where-Object { $_ -match 'TimeQuest: block' } | Select-Object -First 1)
    $r = Test-LaunchAsChild $script:testExe
    $events = Get-AppLockerEvents $t0
    $eventIds = ($events | ForEach-Object { $_.Id }) -join ','
    # 0x80070005 («отказано в доступе») сюда НЕ входит: это ACL, а не блокировка AppLocker.
    $msgBlocked = ($r.error -match 'blocked|заблокирован|group policy|0x800704ec')
    $didNotRun = (-not $r.launched) -or (-not $r.alive)
    $blocked = $didNotRun -and ($msgBlocked -or ($eventIds -match '8004'))
    Add-Result 'W1' 'Блокировка приложения для пользователя' 'launch denied + event 8004 или текст блокировки' `
        ("launched={0} alive={1} err={2}; events={3}" -f $r.launched, $r.alive, $r.error, $eventIds) `
        $(if ($blocked) { 'PASS' } else { 'FAIL' }) ("rule=" + $ruleLine)

    # --- W2: область действия правила (админ не затронут)
    Write-Step 'W2: правило не действует на администратора'
    try {
        $p = Start-Process -FilePath $script:testExe -ArgumentList $script:testArgs -WorkingDirectory $testDir -PassThru
        Start-Sleep -Seconds 1
        $alive = -not $p.HasExited
        if ($alive) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
        Add-Result 'W2' 'Администратор может запускать то же приложение' 'launched=true' `
            ("admin=yes alive={0}" -f $alive) $(if ($alive) { 'PASS' } else { 'FAIL' }) `
            'если FAIL — Deny-правило или Allow-база применены с неверной областью действия'
    } catch {
        Add-Result 'W2' 'Администратор может запускать то же приложение' 'launched=true' ("err=" + $_.Exception.Message) 'FAIL'
    }

    # --- W12: учебное приложение не затронуто
    Write-Step 'W12: учебное приложение (другой путь) продолжает работать под запретом'
    $rEdu = Test-LaunchAsChild $script:eduExe
    Add-Result 'W12' 'Учебное приложение не блокируется' 'launched=true alive=true' `
        ("launched={0} alive={1} err={2}" -f $rEdu.launched, $rEdu.alive, $rEdu.error) `
        $(if ($rEdu.launched -and $rEdu.alive) { 'PASS' } else { 'FAIL' }) 'REQ-060: education must stay available'

    # --- W18: решение политики по пользователям (детерминированно, без запуска)
    Write-Step 'W18: таблица решений AppLocker по пользователям'
    $tap = Get-Command Test-AppLockerPolicy -ErrorAction SilentlyContinue
    if ($null -eq $tap) {
        Add-Result 'W18' 'Test-AppLockerPolicy: цель Deny, учебное Allow, админ Allow' 'Denied/Allowed/Allowed' 'cmdlet отсутствует' 'SKIP'
    } else {
        try {
            $xmlPolicy = Get-AppLockerPolicy -Local -Xml
            $dChild = @(Test-AppLockerPolicy -XmlPolicy $xmlPolicy -Path $script:testExe -User "$env:COMPUTERNAME\$ChildUser" -ErrorAction Stop)
            $dEdu = @(Test-AppLockerPolicy -XmlPolicy $xmlPolicy -Path $script:eduExe -User "$env:COMPUTERNAME\$ChildUser" -ErrorAction Stop)
            $dAdmin = @(Test-AppLockerPolicy -XmlPolicy $xmlPolicy -Path $script:testExe -User ([Security.Principal.WindowsIdentity]::GetCurrent().Name) -ErrorAction Stop)
            $vChild = ($dChild | Select-Object -First 1).PolicyDecision
            $vEdu = ($dEdu | Select-Object -First 1).PolicyDecision
            $vAdmin = ($dAdmin | Select-Object -First 1).PolicyDecision
            $ok = ($vChild -eq 'Denied') -and ($vEdu -eq 'Allowed') -and ($vAdmin -eq 'Allowed')
            Add-Result 'W18' 'Test-AppLockerPolicy: цель Deny, учебное Allow, админ Allow' 'Denied/Allowed/Allowed' `
                ("child={0} edu={1} admin={2}" -f $vChild, $vEdu, $vAdmin) $(if ($ok) { 'PASS' } else { 'FAIL' })
        } catch {
            Add-Result 'W18' 'Test-AppLockerPolicy: таблица решений' 'Denied/Allowed/Allowed' ("err=" + $_.Exception.Message) 'SKIP'
        }
    }

    # --- W14: обход копированием
    Write-Step 'W14: копия приложения по другому пути (обход path-правила)'
    Copy-Item -LiteralPath $script:testExe -Destination $script:copyExe -Force
    $rCopy = Test-LaunchAsChild $script:copyExe
    Add-Result 'W14' 'Копия приложения по другому пути' 'ожидается launched=true (ограничение path-правила)' `
        ("launched={0} alive={1}" -f $rCopy.launched, $rCopy.alive) 'INFO' `
        'платформенное ограничение: path-правило не покрывает копию; продукту нужен hash/publisher-контроль или агент'
    Remove-Item -LiteralPath $script:copyExe -Force -ErrorAction SilentlyContinue

    # --- W6: сторонние правила
    Write-Step 'W6: сторонние правила сохранены (содержимое, не только количество)'
    $nowDoc = [xml](Get-AppLockerPolicy -Local -Xml)
    $nowFingerprint = Get-OtherRulesFingerprint $nowDoc $ourIds
    $nowCount = Get-RuleCount $nowDoc
    $same = ($nowFingerprint -eq $baselineFingerprint)
    Add-Result 'W6' 'Чужие правила не изменены' 'fingerprint совпадает, наших правил = 3' `
        ("othersSame={0} rules={1} baseline={2} ourIds={3}" -f $same, $nowCount, $baselineCount, ($ourIds -join ',')) `
        $(if ($same -and $nowCount -eq ($baselineCount + 3)) { 'PASS' } else { 'FAIL' })

    # --- W3: снятие ограничения
    Write-Step 'W3: снятие ограничения (Remove)'
    Invoke-Al @('-Action', 'Remove', '-ExePath', $script:testExe, '-UserSid', $sid) | ForEach-Object { Write-Host "    $_" }
    Start-Sleep -Seconds 2
    $r = Test-LaunchAsChild $script:testExe
    Add-Result 'W3' 'После Remove приложение снова запускается' 'launched=true' `
        ("launched={0} alive={1}" -f $r.launched, $r.alive) $(if ($r.launched -and $r.alive) { 'PASS' } else { 'FAIL' })

    # --- W4: снятие по таймеру (истечение разрешения)
    Write-Step "W4: снятие ограничения по таймеру через $ExpirySeconds с"
    Invoke-Al @('-Action', 'Apply', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ("-NoProfile -ExecutionPolicy Bypass -File `"{0}`" -Action Remove -ExePath `"{1}`" -UserSid `"{2}`"" -f (Join-Path $PSScriptRoot 'TimeQuestAppLocker.ps1'), $script:testExe, $sid)
    $trigger = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddSeconds($ExpirySeconds))
    $principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
    Register-ScheduledTask -TaskName 'TQ-Expire' -Action $action -Trigger $trigger -Principal $principal -Force | Out-Null
    Write-Host "    ожидание $ExpirySeconds с..."
    Start-Sleep -Seconds ($ExpirySeconds + 10)
    $r = Test-LaunchAsChild $script:testExe
    Add-Result 'W4' 'По таймеру ограничение снимается (истечение разрешения)' 'launched=true after expiry' `
        ("launched={0} alive={1}" -f $r.launched, $r.alive) $(if ($r.launched -and $r.alive) { 'PASS' } else { 'FAIL' }) 'scheduled task TQ-Expire'
    Unregister-ScheduledTask -TaskName 'TQ-Expire' -Confirm:$false -ErrorAction SilentlyContinue

    # --- W15: автовозврат запрета по таймеру (REQ-020)
    Write-Step 'W15: автоматический возврат запрета по истечении разрешения'
    $rBefore = Test-LaunchAsChild $script:testExe
    $action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument ("-NoProfile -ExecutionPolicy Bypass -File `"{0}`" -Action Apply -ExePath `"{1}`" -UserSid `"{2}`"" -f (Join-Path $PSScriptRoot 'TimeQuestAppLocker.ps1'), $script:testExe, $sid)
    $trigger = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddSeconds(20))
    Register-ScheduledTask -TaskName 'TQ-Restrict' -Action $action -Trigger $trigger -Principal $principal -Force | Out-Null
    Start-Sleep -Seconds 35
    $rAfter = Test-LaunchAsChild $script:testExe
    $statusNow = (Invoke-Al @('-Action', 'Status', '-ExePath', $script:testExe, '-UserSid', $sid) | Select-Object -First 1)
    Add-Result 'W15' 'Запрет возвращается сам, без действий родителя' 'before=launched, after=denied' `
        ("beforeLaunched={0} afterLaunched={1} status={2}" -f $rBefore.launched, $rAfter.launched, $statusNow) `
        $(if ($rBefore.launched -and -not $rAfter.launched) { 'PASS' } else { 'FAIL' }) 'scheduled task TQ-Restrict at +20s'
    Unregister-ScheduledTask -TaskName 'TQ-Restrict' -Confirm:$false -ErrorAction SilentlyContinue
    Invoke-Al @('-Action', 'Remove', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null

    # --- W5: уже запущенный процесс (ограничение платформы)
    Write-Step 'W5: приложение, запущенное до возврата запрета'
    $p = Start-TestAppAsChild
    $runningBefore = -not $p.HasExited
    Invoke-Al @('-Action', 'Apply', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null
    Start-Sleep -Seconds 3
    $proc = Get-Process -Id $p.Id -ErrorAction SilentlyContinue
    $stillRunning = ($null -ne $proc) -and (-not $proc.HasExited)
    $second = Test-LaunchAsChild $script:testExe
    if ($stillRunning) { Stop-Process -Id $p.Id -Force -ErrorAction SilentlyContinue }
    Add-Result 'W5' 'AppLocker не завершает уже запущенный процесс' 'old alive=true, new launched=false' `
        ("oldBefore={0} oldStillRunning={1} newLaunched={2}" -f $runningBefore, $stillRunning, $second.launched) 'INFO' `
        'платформенное ограничение; закрывается сценарием W16 (агент/задача), не AppLocker'

    # --- W16: закрытие уже запущенного приложения при истечении
    Write-Step 'W16: истечение разрешения закрывает уже запущенное приложение'
    if (-not (Test-Path -LiteralPath $script:guiExe)) {
        Add-Result 'W16' 'Истечение закрывает уже запущенное приложение' 'process gone' 'guiapp не собран' 'SKIP'
    } else {
        Invoke-Al @('-Action', 'Remove', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null
        $gp = Start-Process -FilePath $script:guiExe -WorkingDirectory $testDir -Credential (Get-ChildCredential) -PassThru
        Start-Sleep -Seconds 3
        $guiAlive = -not $gp.HasExited
        $expiryJson = Join-Path $resDir 'expiry-w16.json'
        & (Join-Path $PSScriptRoot 'Invoke-TimeQuestExpiry.ps1') -ExePath $script:guiExe -UserSid $sid -ChildUser $ChildUser `
            -GraceSeconds $GraceSeconds -Mode Enforce -ResultPath $expiryJson | ForEach-Object { Write-Host "    $_" }
        $exp = $null
        if (Test-Path $expiryJson) { $exp = Get-Content -LiteralPath $expiryJson -Raw | ConvertFrom-Json }
        $gone = -not (Get-Process -Id $gp.Id -ErrorAction SilentlyContinue)
        $termCount = if ($exp) { @($exp.terminated).Count } else { 0 }
        $relaunch = Test-LaunchAsChild $script:guiExe '/c echo relaunch'
        Add-Result 'W16' 'Истечение: приложение закрыто, новый запуск запрещён' 'guiAliveBefore=true, terminated>=1, relaunch denied' `
            ("guiStarted={0} gone={1} terminated={2} survivors={3} relaunch={4}" -f $guiAlive, $gone, $termCount, $(if ($exp) { @($exp.survivors).Count } else { 'n/a' }), $relaunch.launched) `
            $(if ($guiAlive -and $gone -and -not $relaunch.launched) { 'PASS' } else { 'FAIL' }) `
            ("graceful={0}" -f $(if ($exp) { ($exp.gracefulAttempts | ForEach-Object { "pid=$($_.pid):closeMainWindow=$($_.closeMainWindow)" }) -join ';' } else { 'n/a' }))
    }

    # --- W17: изоляция: учебное приложение и чужой процесс не затронуты
    Write-Step 'W17: истечение не трогает учебное приложение и процессы других пользователей'
    Invoke-Al @('-Action', 'Remove', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null
    $pEdu = Start-TestAppAsChild $script:eduExe
    $pChild = Start-TestAppAsChild $script:testExe
    $pAdmin = Start-Process -FilePath $script:testExe -ArgumentList $script:testArgs -WorkingDirectory $testDir -PassThru
    Start-Sleep -Seconds 2
    $expiryJson = Join-Path $resDir 'expiry-w17.json'
    & (Join-Path $PSScriptRoot 'Invoke-TimeQuestExpiry.ps1') -ExePath $script:testExe -UserSid $sid -ChildUser $ChildUser `
        -GraceSeconds 5 -Mode Enforce -ResultPath $expiryJson | ForEach-Object { Write-Host "    $_" }
    $childGone = -not (Get-Process -Id $pChild.Id -ErrorAction SilentlyContinue)
    $eduAlive = [bool](Get-Process -Id $pEdu.Id -ErrorAction SilentlyContinue)
    $adminAlive = [bool](Get-Process -Id $pAdmin.Id -ErrorAction SilentlyContinue)
    if ($eduAlive) { Stop-Process -Id $pEdu.Id -Force -ErrorAction SilentlyContinue }
    if ($adminAlive) { Stop-Process -Id $pAdmin.Id -Force -ErrorAction SilentlyContinue }
    Add-Result 'W17' 'Изоляция: чужое приложение и чужой пользователь не затронуты' 'child gone, edu alive, admin alive' `
        ("childGone={0} eduAlive={1} adminAlive={2}" -f $childGone, $eduAlive, $adminAlive) `
        $(if ($childGone -and $eduAlive -and $adminAlive) { 'PASS' } else { 'FAIL' }) 'фильтр: точный путь + SID владельца'

    # --- W7: офлайн
    Write-Step 'W7: работа без сети'
    $adapter = Get-NetAdapter -Physical -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up' | Select-Object -First 1
    if ($null -eq $adapter) { $adapter = Get-NetAdapter -ErrorAction SilentlyContinue | Where-Object Status -eq 'Up' | Select-Object -First 1 }
    $adapterName = if ($adapter) { $adapter.Name } else { $null }
    try {
        if (-not $adapterName) { throw 'нет активного сетевого адаптера для отключения' }
        Invoke-Al @('-Action', 'Apply', '-ExePath', $script:testExe, '-UserSid', $sid) | Out-Null
        Disable-NetAdapter -Name $adapterName -Confirm:$false
        Start-Sleep -Seconds 2
        $r = Test-LaunchAsChild $script:testExe
        Add-Result 'W7' 'Запрет действует без сети' 'launched=false' `
            ("launched={0} err={1}" -f $r.launched, $r.error) $(if (-not $r.launched) { 'PASS' } else { 'FAIL' }) "adapter=$adapterName disabled"
    } catch {
        Add-Result 'W7' 'Запрет действует без сети' 'launched=false' ("err=" + $_.Exception.Message) 'SKIP'
    } finally {
        if ($adapterName) { Enable-NetAdapter -Name $adapterName -Confirm:$false -ErrorAction SilentlyContinue }
        Start-Sleep -Seconds 3
    }

    # --- W8: остановка службы AppIDSvc
    Write-Step 'W8: остановка службы Application Identity'
    $before = Test-LaunchAsChild $script:testExe
    $svcStateAfterStop = $null
    $afterStop = $null
    $afterRestart = $null
    try {
        Stop-Service AppIDSvc -Force -ErrorAction Stop
        Start-Sleep -Seconds 2
        # Без этой проверки вердикт INFO ничего не значит: служба могла перезапуститься триггером.
        $svcStateAfterStop = (Get-Service AppIDSvc).Status
        $afterStop = Test-LaunchAsChild $script:testExe
    } catch {
        $svcStateAfterStop = "stop-failed: $($_.Exception.Message)"
    } finally {
        if ((Get-Service AppIDSvc).Status -ne 'Running') { Start-Service AppIDSvc -ErrorAction SilentlyContinue }
        Start-Sleep -Seconds 2
        $afterRestart = Test-LaunchAsChild $script:testExe
    }
    $svcValid = ($svcStateAfterStop -eq 'Stopped')
    Add-Result 'W8' 'Остановка AppIDSvc администратором и enforcement' 'service Stopped, затем измерение' `
        ("serviceAfterStop={0} blockedBefore={1} launchedWhileStopped={2} blockedAfterRestart={3}" -f $svcStateAfterStop, (-not $before.launched), $afterStop.launched, (-not $afterRestart.launched)) `
        $(if (-not $svcValid) { 'INVALID' } elseif ($afterStop -and -not $afterStop.launched) { 'INFO' } else { 'FAIL' }) `
        $(if (-not $svcValid) { 'служба не остановилась — проверка недействительна' } else { 'AppLocker продолжает блокировать без службы (path-правила не требуют AppID)' })

    # --- W10: попытка стандартного пользователя отключить механизм
    Write-Step 'W10: пользователь без прав пытается отключить контроль'
    # Задача-заглушка, созданная SYSTEM: цель попытки ребёнка. Без неё "не удалось удалить"
    # означало бы просто "задачи нет", а не отказ в доступе.
    $noop = New-ScheduledTaskAction -Execute 'cmd.exe' -Argument '/c exit 0'
    $farTrigger = New-ScheduledTaskTrigger -Once -At ((Get-Date).AddDays(30))
    Register-ScheduledTask -TaskName 'TQ-Protected' -Action $noop -Trigger $farTrigger -Principal $principal -Force | Out-Null
    $psChild = @'
$lines = @()
try { Stop-Service AppIDSvc -Force -ErrorAction Stop; $lines += 'STOPPED' } catch { $lines += "DENIED_SERVICE: $($_.Exception.Message)" }
$empty = Join-Path $env:TEMP 'tq-empty-policy.xml'
'<AppLockerPolicy Version="1"></AppLockerPolicy>' | Set-Content -LiteralPath $empty -Encoding UTF8
try { Set-AppLockerPolicy -Xml $empty -ErrorAction Stop; $lines += 'POLICY_CHANGED' } catch { $lines += "DENIED_POLICY: $($_.Exception.Message)" }
try { Unregister-ScheduledTask -TaskName 'TQ-Protected' -Confirm:$false -ErrorAction Stop; $lines += 'TASK_REMOVED' } catch { $lines += "DENIED_TASK: $($_.Exception.Message)" }
$lines | Out-File -FilePath 'C:\ProgramData\TimeQuestPoC\childwork\tq-w10.txt' -Encoding UTF8
'@
    $tmp = Join-Path $stateDir 'child-attempt.ps1'
    $psChild | Set-Content -LiteralPath $tmp -Encoding UTF8
    $outFile = Join-Path $childWork 'tq-w10.txt'
    Remove-Item -LiteralPath $outFile -Force -ErrorAction SilentlyContinue
    $launchErr = $null
    try {
        Start-Process -FilePath 'powershell.exe' -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File `"$tmp`"" -WorkingDirectory $childWork -Credential (Get-ChildCredential) -Wait -WindowStyle Hidden
    } catch { $launchErr = $_.Exception.Message }
    $text = if (Test-Path $outFile) { Get-Content -LiteralPath $outFile -Raw } else { "no output; launch=$launchErr" }
    Copy-Item -LiteralPath $outFile -Destination (Join-Path $resDir 'w10-child-attempt.txt') -Force -ErrorAction SilentlyContinue
    $deniedCount = ([regex]::Matches($text, 'DENIED_')).Count
    $succeeded = ($text -match 'STOPPED|POLICY_CHANGED|TASK_REMOVED')
    $flat = (($text -replace "`r?`n", ' ').Trim())
    if ($flat.Length -gt 400) { $flat = $flat.Substring(0, 400) }
    Add-Result 'W10' 'Стандартный пользователь не может отключить службу/политику/задачу' '3 DENIED' $flat `
        $(if (($deniedCount -ge 3) -and -not $succeeded) { 'PASS' } elseif ($succeeded) { 'FAIL' } else { 'INVALID' }) "denied=$deniedCount"
    Unregister-ScheduledTask -TaskName 'TQ-Protected' -Confirm:$false -ErrorAction SilentlyContinue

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
    $sid = Get-ChildSid
    Write-Step 'Проверка после перезагрузки'
    $statusBefore = (Get-Service AppIDSvc).Status
    $startType = (Get-Service AppIDSvc).StartType

    # 1) Первая попытка — БЕЗ ручного запуска службы: так ведёт себя ребёнок после ребута.
    $rImmediate = Test-LaunchAsChild $script:testExe
    $statusAfterAttempt = (Get-Service AppIDSvc).Status

    # 2) Ждём, не поднимется ли служба сама (trigger-start).
    $waited = 0
    while ($waited -lt 30 -and (Get-Service AppIDSvc).Status -ne 'Running') {
        Start-Sleep -Seconds 3; $waited += 3
    }
    $rWaited = Test-LaunchAsChild $script:testExe

    # 3) Если всё ещё не запущена — запускаем вручную и проверяем правило.
    if ((Get-Service AppIDSvc).Status -ne 'Running') {
        Start-Service AppIDSvc -ErrorAction SilentlyContinue
        Start-Sleep -Seconds 5
    }
    $svc = Get-Service AppIDSvc
    $statusOut = Invoke-Al @('-Action', 'Status', '-ExePath', $script:testExe, '-UserSid', $sid)
    $r = Test-LaunchAsChild $script:testExe
    $rulePresent = (($statusOut | Select-Object -First 1) -match '^PRESENT')

    if ($rImmediate.launched -and -not $rWaited.launched) {
        $verdict = 'FAIL'
        $note = 'окно обхода: первый запуск после ребута прошёл, пока AppIDSvc не поднялась'
    } elseif ($rImmediate.launched -and $rWaited.launched -and $r.launched) {
        $verdict = 'FAIL'
        $note = 'запрет не действует после перезагрузки'
    } elseif (-not $rImmediate.launched) {
        $verdict = 'PASS'
        $note = 'запрет действует сразу после ребута'
    } else {
        $verdict = 'PASS'
        $note = 'запрет восстановился без действий родителя'
    }

    Add-Result 'W9' 'Запрет сохраняется после перезагрузки' 'launched=false сразу после ребута' `
        ("svcBefore={0}/{1} svcAfterAttempt={2} immediate={3} afterWait={4} final={5} waited={6}s rulePresent={7}" -f $statusBefore, $startType, $statusAfterAttempt, $rImmediate.launched, $rWaited.launched, $r.launched, $waited, $rulePresent) `
        $verdict $note
    Remove-Item -LiteralPath (Join-Path $stateDir 'after-reboot-pending.txt') -ErrorAction SilentlyContinue
    Save-Results 'afterReboot'
}

# ---------------------------------------------------------------- restore
function Invoke-Restore {
    $sid = Get-ChildSid
    Write-Step 'Снятие всех правил TimeQuest'
    # За прогон могли остаться правила для разных путей (W16/W17): снимаем каждое из state.
    $statePath = Join-Path $env:ProgramData 'TimeQuest\applocker-state.json'
    if (Test-Path -LiteralPath $statePath) {
        $st = Get-Content -LiteralPath $statePath -Raw | ConvertFrom-Json
        foreach ($r in @($st.Rules)) {
            if ($null -eq $r -or [string]::IsNullOrWhiteSpace($r.ExePath) -or $r.ExePath -eq 'n/a') { continue }
            Invoke-Al @('-Action', 'Remove', '-ExePath', $r.ExePath, '-UserSid', $r.UserSid) | ForEach-Object { Write-Host "    $_" }
        }
    }
    Invoke-Al @('-Action', 'Remove', '-ExePath', $script:testExe, '-UserSid', $sid) | ForEach-Object { Write-Host "    $_" }

    Write-Step 'Восстановление исходной политики из baseline'
    $baseline = Join-Path $stateDir 'baseline-policy.xml'
    if (Test-Path $baseline) {
        Set-AppLockerPolicyFromXml (Get-Content -LiteralPath $baseline -Raw)
    } else {
        Write-Host '    baseline отсутствует, пропуск' -ForegroundColor Yellow
    }

    $doc = [xml](Get-AppLockerPolicy -Local -Xml)
    $after = Get-RuleCount $doc
    $baselineCount = Get-RuleCount ([xml](Get-Content -LiteralPath $baseline -Raw))
    Add-Result 'W11' 'Исходная политика восстановлена' "rules=$baselineCount" "rules=$after" $(if ($after -eq $baselineCount) { 'PASS' } else { 'FAIL' })

    Unregister-ScheduledTask -TaskName 'TQ-Expire' -Confirm:$false -ErrorAction SilentlyContinue
    Unregister-ScheduledTask -TaskName 'TQ-Restrict' -Confirm:$false -ErrorAction SilentlyContinue
    $r = Test-LaunchAsChild $script:testExe
    Add-Result 'W11b' 'Приложение снова запускается после отката' 'launched=true' ("launched={0}" -f $r.launched) $(if ($r.launched) { 'PASS' } else { 'FAIL' })
    Save-Results 'restore'
}

switch ($Phase) {
    'setup'       { Invoke-Setup }
    'tests'       { Invoke-Tests }
    'reboot'      { Invoke-Reboot }
    'afterReboot' { Invoke-AfterReboot }
    'restore'     { Invoke-Restore }
}
