#Requires -Version 5.1
# NOTE: admin check is runtime, not #Requires, so the XML logic can be exercised with
# stubbed AppLocker cmdlets in a test harness on a non-Windows host.
<#
.SYNOPSIS
    Точечное управление правилами AppLocker для TimeQuest.

.DESCRIPTION
    Правило запрета адресуется парой (ExePath, UserSid) и получает собственный GUID,
    который сохраняется в state-файле. Apply/Remove работают по принципу
    read-modify-write: читается ТЕКУЩАЯ локальная политика, меняются только наши узлы,
    политика записывается обратно. Чужие правила и коллекции не изменяются.

    ВАЖНО (исправление после прогона 1):
    AppLocker — это allowlist с implicit deny. Если в коллекции Exe есть хотя бы одно
    правило, то всё, что не покрыто Allow-правилом, блокируется для ВСЕХ пользователей,
    независимо от UserOrGroupSid Deny-правила. Поэтому вместе с Deny-правилом
    устанавливается базовая Allow-база:
      * Exe  : Path="*" для Everyone (разрешить всё, что не запрещено явно);
      * Appx : все подписанные пакеты для Everyone (иначе пакетные приложения
               блокируются по умолчанию, как только в Exe-коллекции появляются правила).
    Deny-правило обрабатывается раньше Allow (Microsoft: explicit deny -> explicit allow
    -> implicit deny), поэтому цель блокируется, а остальное продолжает работать.

    Глобальный перевод коллекции в AuditOnly не используется: это отключило бы
    посторонние ограничения.

.PARAMETER Action
    Apply   — добавить/обновить Deny-правило и Allow-базу.
    Remove  — удалить наши правила (Deny и, если других наших Deny нет, Allow-базу).
    Status  — показать наши правила и их область действия.
    Backup  — сохранить текущую ЛОКАЛЬНУЮ политику в файл (для отката).
    Restore — вернуть политику из файла Backup.
    Dump    — записать локальную и действующую политику в каталог для доказательств.

.PARAMETER ExePath
    Полный путь к исполняемому файлу.

.PARAMETER UserSid
    SID учётной записи ребёнка. Без -UserSid правило применится ко всем (не рекомендуется).
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet('Apply', 'Remove', 'Status', 'Backup', 'Restore', 'Dump')]
    [string]$Action,

    [string]$ExePath,

    [string]$UserSid = 'S-1-1-0',

    [string]$StatePath = "$env:ProgramData\TimeQuest\applocker-state.json",

    [string]$DumpDir = "$env:ProgramData\TimeQuest\policy-dumps"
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
        # UTF-8 без BOM: XML-парсер AppLocker не должен спотыкаться о BOM, а кириллица сохраняется.
        [System.IO.File]::WriteAllText($tmp, $xml, (New-Object System.Text.UTF8Encoding($false)))
        Set-AppLockerPolicy -Xml $tmp -ErrorAction Stop
    } finally {
        Remove-Item -LiteralPath $tmp -Force -ErrorAction SilentlyContinue
    }
}

function Escape-Xml([string]$s) {
    return $s.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;')
}

function New-StableId([string]$seed) {
    $md5 = [System.Security.Cryptography.MD5]::Create()
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($seed.ToLowerInvariant())
    return ([guid]::new($md5.ComputeHash($bytes))).ToString()
}

function New-RuleId {
    # Deterministic GUID for (path, sid) so a re-run reuses the same rule instead of duplicating.
    return New-StableId "timequest|$ExePath|$UserSid"
}

function New-BaselineRuleId([string]$kind) {
    return New-StableId "timequest|baseline-$kind|S-1-1-0"
}

function Get-State {
    if (Test-Path -LiteralPath $StatePath) {
        return (Get-Content -LiteralPath $StatePath -Raw | ConvertFrom-Json)
    }
    return [pscustomobject]@{ Rules = @(); Baseline = @() }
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

function Ensure-Collection([xml]$doc, [string]$type) {
    $collections = $doc.SelectNodes('/AppLockerPolicy/RuleCollection')
    foreach ($c in $collections) {
        if ($c.GetAttribute('Type') -eq $type) { return $c }
    }
    $collection = $doc.CreateElement('RuleCollection')
    $collection.SetAttribute('Type', $type)
    $collection.SetAttribute('EnforcementMode', 'Enabled')
    $doc.DocumentElement.AppendChild($collection) | Out-Null
    return $collection
}

function Remove-OurNodes([xml]$doc, [string[]]$ids) {
    $removed = 0
    foreach ($id in $ids) {
        foreach ($n in @($doc.SelectNodes("//*[@Id='$id']"))) {
            if ($null -ne $n -and $null -ne $n.ParentNode) { $n.ParentNode.RemoveChild($n) | Out-Null; $removed++ }
        }
    }
    return $removed
}

function New-ExeAllowAllNode([xml]$doc, [string]$id) {
    $frag = $doc.CreateDocumentFragment()
    $frag.InnerXml = @"
<FilePathRule Id="$id" Name="TimeQuest: allow baseline (all exe)" Description="Baseline so that a TimeQuest Deny rule does not turn AppLocker into deny-all. Remove with the TimeQuest rule." UserOrGroupSid="S-1-1-0" Action="Allow">
  <Conditions>
    <FilePathCondition Path="*" />
  </Conditions>
</FilePathRule>
"@
    return $frag
}

function New-AppxAllowAllNode([xml]$doc, [string]$id) {
    $frag = $doc.CreateDocumentFragment()
    $frag.InnerXml = @"
<FilePublisherRule Id="$id" Name="TimeQuest: allow baseline (signed packaged apps)" Description="Packaged apps stay usable while the TimeQuest Deny rule is active." UserOrGroupSid="S-1-1-0" Action="Allow">
  <Conditions>
    <FilePublisherCondition PublisherName="*" ProductName="*" BinaryName="*">
      <BinaryVersionRange LowSection="0.0.0.0" HighSection="*" />
    </FilePublisherCondition>
  </Conditions>
</FilePublisherRule>
"@
    return $frag
}

function Apply-Block {
    if ([string]::IsNullOrWhiteSpace($ExePath)) { throw 'ExePath is required for Apply.' }
    $ruleId = New-RuleId
    $allowExeId = New-BaselineRuleId 'exe'
    $allowAppxId = New-BaselineRuleId 'appx'
    $doc = Get-PolicyXml

    $exeCollection = Ensure-Collection $doc 'Exe'
    $appxCollection = Ensure-Collection $doc 'Appx'

    # Idempotent: drop our previous nodes, then add fresh ones.
    Remove-OurNodes $doc @($ruleId, $allowExeId, $allowAppxId) | Out-Null

    $exeCollection.AppendChild((New-ExeAllowAllNode $doc $allowExeId)) | Out-Null
    $appxCollection.AppendChild((New-AppxAllowAllNode $doc $allowAppxId)) | Out-Null

    $ruleXml = @"
<FilePathRule Id="$ruleId" Name="TimeQuest: block $(Escape-Xml (Split-Path -Leaf $ExePath))" Description="Managed by TimeQuest" UserOrGroupSid="$(Escape-Xml $UserSid)" Action="Deny">
  <Conditions>
    <FilePathCondition Path="$(Escape-Xml $ExePath)" />
  </Conditions>
</FilePathRule>
"@
    $ruleNode = $doc.CreateDocumentFragment()
    $ruleNode.InnerXml = $ruleXml
    $exeCollection.AppendChild($ruleNode) | Out-Null

    Set-AppLockerPolicyFromXml $doc.OuterXml

    $state = Get-State
    $state.Rules = @(@($state.Rules) | Where-Object { $_ -and $_.Id -ne $ruleId }) + @([pscustomobject]@{
        Id = $ruleId; ExePath = $ExePath; UserSid = $UserSid; AppliedUtc = (Get-Date).ToUniversalTime().ToString('o')
    })
    $state | Add-Member -NotePropertyName Baseline -NotePropertyValue @($allowExeId, $allowAppxId) -Force
    Save-State $state
    Write-Output "APPLIED deny rule $ruleId for $ExePath (sid $UserSid)"
    Write-Output "APPLIED baseline allow rules: exe=$allowExeId appx=$allowAppxId (Everyone)"
}

function Remove-Block {
    if ([string]::IsNullOrWhiteSpace($ExePath)) { throw 'ExePath is required for Remove.' }
    $ruleId = New-RuleId
    $doc = Get-PolicyXml
    $removed = Remove-OurNodes $doc @($ruleId)

    $state = Get-State
    $remaining = @(@($state.Rules) | Where-Object { $_ -and $_.Id -ne $ruleId })
    $baselineIds = @()
    if ($null -ne $state.Baseline) { $baselineIds = @($state.Baseline) }

    if ($remaining.Count -eq 0 -and $baselineIds.Count -gt 0) {
        # Last TimeQuest deny rule: the allow baseline must go too, otherwise we would
        # leave a policy that allows everything (weaker than the original "no policy").
        $removed += Remove-OurNodes $doc $baselineIds
        Write-Output "REMOVED baseline allow rules ($($baselineIds -join ','))"
    }

    if ($removed -eq 0) { Write-Output "NOTHING TO REMOVE (rule $ruleId absent)"; return }
    Set-AppLockerPolicyFromXml $doc.OuterXml

    $state.Rules = $remaining
    if ($remaining.Count -eq 0) { $state.Baseline = @() }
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
        Write-Output "  Path=$($node.SelectSingleNode('Conditions/FilePathCondition').GetAttribute('Path'))"
    }
    foreach ($kind in @('exe', 'appx')) {
        $bid = New-BaselineRuleId $kind
        $bnode = $doc.SelectSingleNode("//*[@Id='$bid']")
        Write-Output ("  baseline {0}: {1}" -f $kind, $(if ($null -eq $bnode) { 'ABSENT' } else { 'PRESENT' }))
    }
    foreach ($type in @('Exe', 'Msi', 'Script', 'Dll', 'Appx')) {
        $c = $doc.SelectSingleNode("/AppLockerPolicy/RuleCollection[@Type='$type']")
        $count = if ($null -eq $c) { 0 } else { @($c.ChildNodes | Where-Object { $_.NodeType -eq 'Element' }).Count }
        Write-Output ("  collection {0}: {1} rule(s)" -f $type, $count)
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
}

function Dump-Policy {
    if (-not (Test-Path -LiteralPath $DumpDir)) { New-Item -ItemType Directory -Path $DumpDir -Force | Out-Null }
    $stamp = (Get-Date).ToString('yyyyMMdd-HHmmss')
    $local = Join-Path $DumpDir "local-policy-$stamp.xml"
    (Get-AppLockerPolicy -Local -Xml) | Set-Content -LiteralPath $local -Encoding UTF8
    Write-Output "LOCAL $local"
    try {
        $eff = Join-Path $DumpDir "effective-policy-$stamp.xml"
        (Get-AppLockerPolicy -Effective -Xml) | Set-Content -LiteralPath $eff -Encoding UTF8
        Write-Output "EFFECTIVE $eff"
    } catch {
        Write-Output "EFFECTIVE unavailable: $($_.Exception.Message)"
    }
}

switch ($Action) {
    'Apply'   { Apply-Block }
    'Remove'  { Remove-Block }
    'Status'  { Show-Status }
    'Backup'  { Backup-Policy }
    'Restore' { Restore-Policy }
    'Dump'    { Dump-Policy }
}
