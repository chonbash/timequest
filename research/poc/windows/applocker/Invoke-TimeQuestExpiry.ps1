#Requires -Version 5.1
<#
.SYNOPSIS
    Истечение разрешения TimeQuest: вернуть запрет и прекратить уже запущенное приложение.

.DESCRIPTION
    Закрывает продуктовый пробел W5: AppLocker блокирует только НОВЫЙ запуск и не
    завершает процесс, стартовавший до возврата запрета. Скрипт делает ровно то, что
    должен делать управляющий компонент в момент истечения:

      1. применяет Deny-правило (новый запуск блокируется немедленно, до закрытия);
      2. находит процессы ТОЛЬКО этого exe и ТОЛЬКО этого пользователя (точный путь +
         владелец по SID);
      3. предупреждает пользователя (msg.exe в его сессию) и просит приложение
         закрыться штатно: CloseMainWindow -> WM_CLOSE, что даёт приложению показать
         свой диалог сохранения;
      4. ждёт GraceSeconds;
      5. завершает оставшиеся процессы и пишет аудит в JSON.

    Не трогает: учебные приложения (другой путь), системные процессы, процессы других
    пользователей, всю сессию пользователя (никакого logoff).

    Ограничение, подтверждаемое экспериментом: корректное закрытие GUI-приложения
    возможно только из той же сессии пользователя. Служба/задача SYSTEM работает в
    сессии 0 и не может перечислить окна чужой сессии, поэтому в продукте нужен
    per-session helper (задача, запускаемая в сессии ребёнка) с -Mode CloseOnly;
    принудительное завершение по PID работает и из сессии 0.

.PARAMETER ExePath
    Полный путь к развлекательному приложению.

.PARAMETER UserSid
    SID ребёнка: процессы других пользователей не затрагиваются.

.PARAMETER ChildUser
    Имя учётной записи для предупреждения через msg.exe (необязательно).

.PARAMETER GraceSeconds
    Сколько секунд даётся на штатное закрытие/сохранение после предупреждения.

.PARAMETER Mode
    Enforce   — запрет + предупреждение + закрытие + завершение (по умолчанию).
    CloseOnly — предупреждение + закрытие + завершение, политика не меняется
                (запускать в сессии ребёнка как helper).
    ApplyOnly — только запрет, без работы с процессами.

.PARAMETER ResultPath
    Куда записать JSON-аудит.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ExePath,

    [Parameter(Mandatory = $true)]
    [string]$UserSid,

    [string]$ChildUser,

    [int]$GraceSeconds = 20,

    [ValidateSet('Enforce', 'CloseOnly', 'ApplyOnly')]
    [string]$Mode = 'Enforce',

    [string]$ResultPath = 'C:\TimeQuest\results\expiry.json',

    [string]$AppLockerScript = (Join-Path $PSScriptRoot 'TimeQuestAppLocker.ps1')
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8; $OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }

$result = [ordered]@{
    atUtc            = (Get-Date).ToUniversalTime().ToString('o')
    mode             = $Mode
    exePath          = $ExePath
    userSid          = $UserSid
    policyApplied    = $false
    warningSent      = $false
    processesBefore  = @()
    gracefulAttempts = @()
    terminated       = @()
    survivors        = @()
    policyOutput     = @()
    error            = $null
}

function Get-OwnerSid($proc) {
    try {
        $owner = Invoke-CimMethod -InputObject $proc -MethodName GetOwner -ErrorAction Stop
        if ($owner.ReturnValue -ne 0) { return $null }
        $acct = "$($owner.Domain)\$($owner.User)"
        return (New-Object System.Security.Principal.NTAccount($acct)).Translate([System.Security.Principal.SecurityIdentifier]).Value
    } catch {
        return $null
    }
}

function Get-TargetProcesses {
    # Точный путь + владелец. Get-Process/CloseMainWindow не используются для отбора:
    # имя exe может совпасть у другого пользователя.
    $all = @(Get-CimInstance Win32_Process -ErrorAction Stop)
    $targets = @()
    foreach ($p in $all) {
        if ($null -eq $p.ExecutablePath) { continue }
        if ($p.ExecutablePath -ine $ExePath) { continue }
        $sid = Get-OwnerSid $p
        if ($sid -ne $UserSid) { continue }
        $targets += [pscustomobject]@{
            Pid        = [int]$p.ProcessId
            Name       = $p.Name
            SessionId  = [int]$p.SessionId
            Path       = $p.ExecutablePath
            OwnerSid   = $sid
            StartedUtc = $(try { $p.CreationDate.ToUniversalTime().ToString('o') } catch { $null })
        }
    }
    return $targets
}

function Send-UserWarning([string]$text) {
    if ([string]::IsNullOrWhiteSpace($ChildUser)) { return $false }
    try {
        $msg = Join-Path $env:SystemRoot 'System32\msg.exe'
        if (-not (Test-Path -LiteralPath $msg)) { return $false }
        & $msg $ChildUser /TIME:30 $text 2>&1 | Out-Null
        return ($LASTEXITCODE -eq 0)
    } catch {
        return $false
    }
}

function Invoke-GracefulClose($procInfo) {
    $attempt = [ordered]@{ pid = $procInfo.Pid; closeMainWindow = $false; error = $null }
    try {
        $gp = Get-Process -Id $procInfo.Pid -ErrorAction Stop
        $attempt.closeMainWindow = [bool]$gp.CloseMainWindow()
    } catch {
        $attempt.error = $_.Exception.Message
    }
    return $attempt
}

function Stop-TargetProcess($procInfo) {
    try {
        $p = Get-CimInstance Win32_Process -Filter "ProcessId=$($procInfo.Pid)" -ErrorAction Stop
        $r = Invoke-CimMethod -InputObject $p -MethodName Terminate -Arguments @{ Reason = 0 } -ErrorAction Stop
        return ($r.ReturnValue -eq 0)
    } catch {
        return $false
    }
}

try {
    if ($Mode -ne 'CloseOnly') {
        $policyOut = & $AppLockerScript -Action Apply -ExePath $ExePath -UserSid $UserSid
        $result.policyOutput = @($policyOut)
        $result.policyApplied = $true
    }

    $before = @(Get-TargetProcesses)
    $result.processesBefore = $before
    if ($before.Count -eq 0) {
        Write-Output 'NO TARGET PROCESSES RUNNING'
    } else {
        $result.warningSent = Send-UserWarning 'Время вышло. Сохраните работу: приложение будет закрыто через несколько секунд.'
        foreach ($p in $before) { $result.gracefulAttempts += (Invoke-GracefulClose $p) }

        $deadline = (Get-Date).AddSeconds($GraceSeconds)
        while ((Get-Date) -lt $deadline) {
            Start-Sleep -Seconds 1
            if (@(Get-TargetProcesses).Count -eq 0) { break }
        }

        foreach ($p in @(Get-TargetProcesses)) {
            if (Stop-TargetProcess $p) { $result.terminated += $p } else { $result.survivors += $p }
        }
        Start-Sleep -Seconds 1
        $result.survivors = @(Get-TargetProcesses)
    }
} catch {
    $result.error = $_.Exception.Message
} finally {
    $dir = Split-Path -Parent $ResultPath
    if ($dir -and -not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $result | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $ResultPath -Encoding UTF8
    Write-Output ("expiry: applied={0} before={1} terminated={2} survivors={3}" -f `
        $result.policyApplied, @($result.processesBefore).Count, @($result.terminated).Count, @($result.survivors).Count)
    Write-Output ("result: {0}" -f $ResultPath)
}
