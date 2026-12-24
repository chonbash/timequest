#Requires -Version 5.1
#Requires -RunAsAdministrator
<#
.SYNOPSIS
    Регистрирует одноразовую задачу, которая снимает запрет TimeQuest через N секунд.

.DESCRIPTION
    Это «Expire» для Windows: AppLocker не имеет расписаний, поэтому возврат политики
    выполняет планировщик. Задача запускается от SYSTEM и вызывает только Remove для
    конкретного правила — остальные правила не затрагиваются.

.EXAMPLE
    .\Set-TimeQuestExpiry.ps1 -InSeconds 120 -ExePath 'C:\Games\test\app.exe' -UserSid 'S-1-5-21-...'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][int]$InSeconds,
    [Parameter(Mandatory = $true)][string]$ExePath,
    [string]$UserSid = 'S-1-1-0',
    [string]$TaskName = 'TimeQuest-AppLocker-Expire'
)

$ErrorActionPreference = 'Stop'
$script = Join-Path $PSScriptRoot 'TimeQuestAppLocker.ps1'
if (-not (Test-Path -LiteralPath $script)) { throw "Не найден $script" }

$when = (Get-Date).AddSeconds($InSeconds)
$arg = "-NoProfile -ExecutionPolicy Bypass -File `"$script`" -Action Remove -ExePath `"$ExePath`" -UserSid `"$UserSid`""

$action = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $arg
$trigger = New-ScheduledTaskTrigger -Once -At $when
$principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
$settings = New-ScheduledTaskSettingsSet -DeleteExpiredTaskAfter (New-TimeSpan -Minutes 10) -StartWhenAvailable

Register-ScheduledTask -TaskName $TaskName -Action $action -Trigger $trigger -Principal $principal -Settings $settings -Force | Out-Null

Write-Output "Задача '$TaskName' зарегистрирована: снятие запрета в $($when.ToString('HH:mm:ss')) для $ExePath"
Write-Output "Проверить: Get-ScheduledTask -TaskName $TaskName | Get-ScheduledTaskInfo"
Write-Output "Отменить:  Unregister-ScheduledTask -TaskName $TaskName -Confirm:`$false"
