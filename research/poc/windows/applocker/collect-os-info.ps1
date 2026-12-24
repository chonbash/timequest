# TimeQuest — сбор параметров гостевой Windows (только чтение)
# Запускается внутри ВМ. Ничего не меняет: ни политик, ни служб, ни реестра.
# Результат: C:\TimeQuest\results\os-info.json + вывод в консоль.

$ErrorActionPreference = 'Continue'
$outDir = 'C:\TimeQuest\results'
New-Item -ItemType Directory -Path $outDir -Force | Out-Null

function Try-Get([scriptblock]$block) {
    try { & $block } catch { "ERROR: $($_.Exception.Message)" }
}

$os = Get-CimInstance Win32_OperatingSystem
$cs = Get-CimInstance Win32_ComputerSystem

$info = [ordered]@{
    collectedAtUtc      = (Get-Date).ToUniversalTime().ToString('o')
    computerName        = $env:COMPUTERNAME
    caption             = $os.Caption
    version             = $os.Version
    buildNumber         = $os.BuildNumber
    osArchitecture      = $os.OSArchitecture
    processorArch         = $env:PROCESSOR_ARCHITECTURE
    processorIdentifier = $env:PROCESSOR_IDENTIFIER
    is64BitOS           = [Environment]::Is64BitOperatingSystem
    psVersion           = $PSVersionTable.PSVersion.ToString()
    manufacturer        = $cs.Manufacturer
    model               = $cs.Model
    isAdmin             = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    currentUser         = [Security.Principal.WindowsIdentity]::GetCurrent().Name

    appIDSvc = Try-Get { Get-Service -Name AppIDSvc | Select-Object Name, Status, StartType | ConvertTo-Json -Compress }
    appLockerCmdlet = Try-Get { (Get-Command Get-AppLockerPolicy -ErrorAction Stop).Source }
    appLockerXml = Try-Get {
        $x = Get-AppLockerPolicy -Local -Xml -ErrorAction Stop
        if ($x.Length -gt 4000) { $x.Substring(0, 4000) } else { $x }
    }
    ruleCounts = Try-Get {
        $p = [xml](Get-AppLockerPolicy -Local -Xml)
        $result = @{}
        foreach ($c in $p.AppLockerPolicy.RuleCollection) {
            $result[$c.Type] = @($c.ChildNodes | Where-Object { $_.NodeType -eq 'Element' }).Count
        }
        $result | ConvertTo-Json -Compress
    }
    localUsers = Try-Get {
        Get-LocalUser | Select-Object Name, Enabled, PrincipalSource,
            @{n = 'Groups'; e = { (Get-LocalGroup | Where-Object { (Get-LocalGroupMember $_ -ErrorAction SilentlyContinue).Name -contains "$env:COMPUTERNAME\$($_.Name)" } | Select-Object -ExpandProperty Name) -join ',' } } |
            ConvertTo-Json -Depth 3 -Compress
    }
    hotfixes = Try-Get { (Get-HotFix | Sort-Object InstalledOn -Descending | Select-Object -First 15 HotFixID, InstalledOn | ConvertTo-Json -Compress) }
    defenderTamper = Try-Get { (Get-MpComputerStatus | Select-Object IsTamperProtected, RealTimeProtectionEnabled | ConvertTo-Json -Compress) }
    eventLogs = Try-Get { (Get-WinEvent -ListLog 'Microsoft-Windows-AppLocker/*' -ErrorAction SilentlyContinue | Select-Object LogName, IsEnabled | ConvertTo-Json -Compress) }
    virtualized = Try-Get { (Get-CimInstance Win32_ComputerSystem | Select-Object Manufacturer, Model, HypervisorPresent | ConvertTo-Json -Compress) }
}

$json = $info | ConvertTo-Json -Depth 5
$json | Set-Content -LiteralPath (Join-Path $outDir 'os-info.json') -Encoding UTF8
$json
