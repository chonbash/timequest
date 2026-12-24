# Test harness for TimeQuestAppLocker.ps1.
#
# Runs on any host with PowerShell (including macOS/Linux pwsh) by stubbing the two
# AppLocker cmdlets. It verifies the XML logic only:
#   - our rule is inserted and targets the given SID,
#   - a third-party rule survives Apply and Remove,
#   - Remove is idempotent and does not touch other rules,
#   - Status reports presence/absence correctly.
# It does NOT verify that Windows enforces the policy. That requires a real Windows VM.
#
# Usage:  pwsh -NoProfile -File test-harness.ps1

$ErrorActionPreference = 'Stop'

$sample = @'
<AppLockerPolicy Version="1">
  <RuleCollection Type="Exe" EnforcementMode="Enabled">
    <FilePathRule Id="99999999-9999-9999-9999-999999999999" Name="Third party allow" Description="" UserOrGroupSid="S-1-1-0" Action="Allow">
      <Conditions><FilePathCondition Path="C:\Windows\*" /></Conditions>
    </FilePathRule>
  </RuleCollection>
</AppLockerPolicy>
'@

$global:PolicyXml = $sample
$global:SetCalls = 0

function global:Get-AppLockerPolicy {
    param([switch]$Local, [switch]$Effective, [switch]$Xml)
    return $global:PolicyXml
}
function global:Set-AppLockerPolicy {
    # Реальный командлет принимает -Xml как ПУТЬ к файлу; повторяем это поведение.
    param([Parameter(Mandatory = $true)][string]$Xml)
    if (Test-Path -LiteralPath $Xml) { $global:PolicyXml = Get-Content -LiteralPath $Xml -Raw }
    else { $global:PolicyXml = $Xml }
    $global:SetCalls++
}

$script = Join-Path $PSScriptRoot 'TimeQuestAppLocker.ps1'
$state = Join-Path ([System.IO.Path]::GetTempPath()) ("tq-state-{0}.json" -f ([guid]::NewGuid()))
$exe = 'C:\Games\YouTube\youtube.exe'
$sid = 'S-1-5-21-1111111111-2222222222-3333333333-1002'
$failures = 0

function Check([string]$name, [bool]$ok, [string]$detail = '') {
    if ($ok) { Write-Output "PASS  $name" }
    else { Write-Output "FAIL  $name $detail"; $script:failures++ }
}

# --- Apply ---
& $script -Action Apply -ExePath $exe -UserSid $sid -StatePath $state | Out-Null
$doc = [xml]$global:PolicyXml
$rules = @($doc.SelectNodes("/AppLockerPolicy/RuleCollection[@Type='Exe']/FilePathRule"))
Check 'Apply keeps third-party rule' ($rules.Count -eq 3) "count=$($rules.Count)"
$ours = $doc.SelectSingleNode("/AppLockerPolicy/RuleCollection[@Type='Exe']/FilePathRule[@UserOrGroupSid='$sid']")
Check 'Our rule exists' ($null -ne $ours)
Check 'Our rule is Deny' ($null -ne $ours -and $ours.GetAttribute('Action') -eq 'Deny')
Check 'Our rule path matches' ($null -ne $ours -and $ours.SelectSingleNode('Conditions/FilePathCondition').GetAttribute('Path') -eq $exe)
Check 'Third-party rule untouched' ($null -ne $doc.SelectSingleNode("/AppLockerPolicy/RuleCollection[@Type='Exe']/FilePathRule[@Id='99999999-9999-9999-9999-999999999999']"))
Check 'EnforcementMode unchanged' ($doc.SelectSingleNode("/AppLockerPolicy/RuleCollection[@Type='Exe']").GetAttribute('EnforcementMode') -eq 'Enabled')
$allowAll = @($doc.SelectNodes("/AppLockerPolicy/RuleCollection[@Type='Exe']/FilePathRule[@Action='Allow']") | Where-Object { $_.SelectSingleNode('Conditions/FilePathCondition').GetAttribute('Path') -eq '*' })
Check 'Allow baseline (Path=*) present' ($allowAll.Count -eq 1) "count=$($allowAll.Count)"
$appx = @($doc.SelectNodes("/AppLockerPolicy/RuleCollection[@Type='Appx']/FilePublisherRule"))
Check 'Packaged-app Allow baseline present' ($appx.Count -eq 1) "count=$($appx.Count)"

# --- Apply again: idempotent, still two rules ---
& $script -Action Apply -ExePath $exe -UserSid $sid -StatePath $state | Out-Null
$doc = [xml]$global:PolicyXml
$rules2 = @($doc.SelectNodes("/AppLockerPolicy/RuleCollection[@Type='Exe']/FilePathRule"))
Check 'Re-Apply does not duplicate' ($rules2.Count -eq 3) "count=$($rules2.Count)"

# --- Status ---
$status = & $script -Action Status -ExePath $exe -UserSid $sid -StatePath $state | Out-String
Check 'Status reports PRESENT' ($status -match 'PRESENT')

# --- Remove ---
& $script -Action Remove -ExePath $exe -UserSid $sid -StatePath $state | Out-Null
$doc = [xml]$global:PolicyXml
$remaining = @($doc.SelectNodes("/AppLockerPolicy/RuleCollection[@Type='Exe']/FilePathRule"))
Check 'Remove deletes only our rule' ($remaining.Count -eq 1) "count=$($remaining.Count)"
Check 'Third-party rule survives Remove' ($null -ne $doc.SelectSingleNode("/AppLockerPolicy/RuleCollection[@Type='Exe']/FilePathRule[@Id='99999999-9999-9999-9999-999999999999']"))

# --- Remove again: no-op ---
$out = & $script -Action Remove -ExePath $exe -UserSid $sid -StatePath $state | Out-String
Check 'Remove is idempotent' ($out -match 'NOTHING TO REMOVE')

# --- Restore ---
& $script -Action Backup -ExePath $exe -UserSid $sid -StatePath $state | Out-Null
& $script -Action Apply  -ExePath $exe -UserSid $sid -StatePath $state | Out-Null
& $script -Action Restore -ExePath $exe -UserSid $sid -StatePath $state | Out-Null
$doc = [xml]$global:PolicyXml
$afterRestore = @($doc.SelectNodes("/AppLockerPolicy/RuleCollection[@Type='Exe']/FilePathRule"))
Check 'Restore returns to backup state' ($afterRestore.Count -eq 1) "count=$($afterRestore.Count)"

Remove-Item -LiteralPath $state -ErrorAction SilentlyContinue
Write-Output ""
if ($failures -eq 0) { Write-Output "ALL CHECKS PASSED (XML logic only; enforcement not tested)" ; exit 0 }
else { Write-Output "$failures CHECK(S) FAILED"; exit 1 }
