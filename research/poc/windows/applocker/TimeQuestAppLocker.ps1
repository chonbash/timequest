#Requires -Version 5.1
# NOTE: admin check is runtime, not #Requires, so the XML logic can be exercised with
# stubbed AppLocker cmdlets in a test harness on a non-Windows host.
<#
.SYNOPSIS
    Точечное управление одним правилом AppLocker для TimeQuest.

.DESCRIPTION
    Правило адресуется парой (ExePath, UserSid) и получает собственный GUID, который
    сохраняется в state-файле. Apply/Remove работают по принципу read-modify-write:
    читается ТЕКУЩАЯ политика, меняется только наше правило, политика записывается
    обратно. Чужие правила и коллекции не изменяются.

    Глобальный перевод коллекции в AuditOnly не используется: это отключило бы
    посторонние ограничения (см. FND-005).

.PARAMETER Action
    Apply  — добавить/обновить наше правило запрета.
    Remove — удалить только наше правило.
    Status — показать, присутствует ли правило в действующей политике.
    Backup — сохранить текущую ЛОКАЛЬНУЮ политику в файл (для отката).
    Restore — вернуть политику из файла Backup (полный откат эксперимента).

.PARAMETER ExePath
    Полный путь к исполняемому файлу, например
    C:\Users\Child\AppData\Local\Programs\YouTube\youtube.exe

.PARAMETER UserSid
    SID учётной записи ребёнка. Получить:
      (New-Object System.Security.Principal.NTAccount('PHOENIX\child')).Translate([System.Security.Principal.SecurityIdentifier]).Value
    Без -UserSid правило применится ко всем пользователям (не рекомендуется).

.EXAMPLE
    .\TimeQuestAppLocker.ps1 -Action Apply -ExePath 'C:\Games\game.exe' -UserSid 'S-1-5-21-...'
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('Apply', 'Remove', 'Status', 'Backup', 'Restore')]
    [string]$Action,

    [string]$ExePath,

    [string]$UserSid = 'S-1-1-0',   # Everyone by default; pass the child's SID explicitly

    [string]$StatePath = "$env:ProgramData\TimeQuest\applocker-state.json"
)

$ErrorActionPreference = 'Stop'
try { [Console]::OutputEncoding = [System.Text.Encoding]::UTF8; $OutputEncoding = [System.Text.Encoding]::UTF8 } catch { }


if ($env:OS -eq 'Windows_NT') {
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) { throw 'Run this script from an elevated PowerShell (Run as Administrator).' }
}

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

function Escape-Xml([string]$s) {
    return $s.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;')
}

function Get-State {
    if (Test-Path -LiteralPath $StatePath) {
        return (Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json)
    }
    return [pscustomobject]@{ Rules = @() }
}

function Save-State($state) {
    $dir = Split-Path -Parent $StatePath
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $state | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $StatePath -Encoding UTF8
}

function Get-PolicyXml {
    # Local policy only: a home PC has no GPO, and writing Effective policy back would
    # duplicate GPO rules into local policy. Domain scenarios are out of scope here.
    $xml = Get-AppLockerPolicy -Local -Xml -ErrorAction Stop
    return [xml]$xml
}

function New-RuleId {
    # Deterministic GUID for (path, sid) so a re-run reuses the same rule instead of duplicating.
    $md5 = [System.Security.Cryptography.MD5]::Create()
    $bytes = [System.Text.Encoding]::UTF8.GetBytes("timequest|$ExePath|$UserSid".ToLowerInvariant())
    $hash = $md5.ComputeHash($bytes)
    return ([guid]::new($hash)).ToString()
}

function Ensure-ExeCollection([xml]$doc) {
    $collections = $doc.SelectNodes('/AppLockerPolicy/RuleCollection')
    foreach ($c in $collections) {
        if ($c.GetAttribute('Type') -eq 'Exe') { return $c }
    }
    $collection = $doc.CreateElement('RuleCollection')
    $collection.SetAttribute('Type', 'Exe')
    $collection.SetAttribute('EnforcementMode', 'Enabled')
    $doc.DocumentElement.AppendChild($collection) | Out-Null
    return $collection
}

function Apply-Block {
    if ([string]::IsNullOrWhiteSpace($ExePath)) { throw 'ExePath is required for Apply.' }
    $ruleId = New-RuleId
    $doc = Get-PolicyXml
    $collection = Ensure-ExeCollection $doc

    # Remove an existing rule with the same id (idempotent update).
    foreach ($existing in @($collection.SelectNodes("FilePathRule[@Id='$ruleId']"))) {
        $existing.ParentNode.RemoveChild($existing) | Out-Null
    }

    $ruleXml = @"
<FilePathRule Id="$ruleId" Name="TimeQuest: block $(Escape-Xml (Split-Path -Leaf $ExePath))" Description="Managed by TimeQuest" UserOrGroupSid="$(Escape-Xml $UserSid)" Action="Deny">
  <Conditions>
    <FilePathCondition Path="$(Escape-Xml $ExePath)" />
  </Conditions>
</FilePathRule>
"@

    $ruleNode = $doc.CreateDocumentFragment()
    $ruleNode.InnerXml = $ruleXml
    $collection.AppendChild($ruleNode) | Out-Null

    Set-AppLockerPolicyFromXml $doc.OuterXml

    $state = Get-State
    $state.Rules = @($state.Rules | Where-Object { $_.Id -ne $ruleId }) + @([pscustomobject]@{
        Id = $ruleId; ExePath = $ExePath; UserSid = $UserSid; AppliedUtc = (Get-Date).ToUniversalTime().ToString('o')
    })
    Save-State $state
    Write-Output "APPLIED rule $ruleId for $ExePath (sid $UserSid)"
}

function Remove-Block {
    if ([string]::IsNullOrWhiteSpace($ExePath)) { throw 'ExePath is required for Remove.' }
    $ruleId = New-RuleId
    $doc = Get-PolicyXml
    $collection = $doc.SelectSingleNode("/AppLockerPolicy/RuleCollection[@Type='Exe']")
    if ($null -eq $collection) { Write-Output "NOTHING TO REMOVE (no Exe collection)"; return }

    $nodes = @($collection.SelectNodes("FilePathRule[@Id='$ruleId']"))
    if ($nodes.Count -eq 0) { Write-Output "NOTHING TO REMOVE (rule $ruleId absent)"; return }

    foreach ($n in $nodes) { $n.ParentNode.RemoveChild($n) | Out-Null }
    Set-AppLockerPolicyFromXml $doc.OuterXml

    $state = Get-State
    $state.Rules = @($state.Rules | Where-Object { $_.Id -ne $ruleId })
    Save-State $state
    Write-Output "REMOVED rule $ruleId (other rules untouched)"
}

function Show-Status {
    $ruleId = New-RuleId
    $doc = Get-PolicyXml
    $node = $doc.SelectSingleNode("/AppLockerPolicy/RuleCollection[@Type='Exe']/FilePathRule[@Id='$ruleId']")
    if ($null -eq $node) {
        Write-Output "ABSENT $ruleId"
    } else {
        Write-Output "PRESENT $ruleId"
        Write-Output "  Action=$($node.GetAttribute('Action')) Sid=$($node.GetAttribute('UserOrGroupSid'))"
        Write-Output "  RuleCountInExeCollection=$($doc.SelectNodes("/AppLockerPolicy/RuleCollection[@Type='Exe']/FilePathRule").Count)"
    }
    Write-Output "StateFile=$StatePath"
}

function Backup-Policy {
    $doc = Get-PolicyXml
    $dir = Split-Path -Parent $StatePath
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $stamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
    $file = Join-Path $dir "applocker-backup-$stamp.xml"
    $doc.OuterXml | Set-Content -LiteralPath $file -Encoding UTF8
    Write-Output "BACKUP $file"
    $state = Get-State
    $state | Add-Member -NotePropertyName LastBackup -NotePropertyValue $file -Force
    Save-State $state
}

function Restore-Policy {
    $state = Get-State
    if (-not $state.LastBackup) { throw 'No backup recorded. Run -Action Backup first.' }
    if (-not (Test-Path -LiteralPath $state.LastBackup)) { throw "Backup file missing: $($state.LastBackup)" }
    $xml = Get-Content -LiteralPath $state.LastBackup -Raw
    Set-AppLockerPolicyFromXml $xml
    Write-Output "RESTORED from $($state.LastBackup)"
    Write-Output "Verify: the rule count must match the count at backup time."
}

switch ($Action) {
    'Apply'   { Apply-Block }
    'Remove'  { Remove-Block }
    'Status'  { Show-Status }
    'Backup'  { Backup-Policy }
    'Restore' { Restore-Policy }
}
