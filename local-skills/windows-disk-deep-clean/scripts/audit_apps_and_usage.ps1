<#
.SYNOPSIS
    Read-only collector for installed apps, Store Appx, Windows FeatureUsage app switch counts,
    startup items, third-party services, Docker usage, WSL distributions, and pagefile/hiberfil.
.EXAMPLE
    powershell -NoProfile -ExecutionPolicy Bypass -File .\audit_apps_and_usage.ps1 -OutputDir "C:\temp\audit"
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$OutputDir
)

$ErrorActionPreference = 'SilentlyContinue'
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
New-Item -ItemType Directory -Force -Path $OutputDir | Out-Null

# 1. Registry Installed Apps (3 hives)
$regPaths = @(
    'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'HKCU:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*'
)
$apps = foreach ($rp in $regPaths) {
    Get-ItemProperty $rp -ErrorAction SilentlyContinue | Where-Object { $_.DisplayName } | Select-Object `
        DisplayName, DisplayVersion, Publisher, InstallDate, InstallLocation, UninstallString,
        @{N='EstimatedSizeMB';E={if($_.EstimatedSize){[math]::Round($_.EstimatedSize / 1024, 1)}else{0}}},
        @{N='Scope';E={if($rp -like 'HKCU*'){'User'}elseif($rp -like '*WOW6432*'){'Machine32'}else{'Machine64'}}}
}
$apps | Sort-Object { [double]$_.EstimatedSizeMB } -Descending | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDir 'installed_apps.csv')
Write-Host ("Registry installed apps exported: {0}" -f $apps.Count)

# 2. Removable Store Appx Packages
$appx = Get-AppxPackage -ErrorAction SilentlyContinue | Where-Object { -not $_.IsFramework -and -not $_.NonRemovable } |
    Select-Object Name, Version, PublisherId, InstallLocation
$appx | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDir 'appx_packages.csv')
Write-Host ("Removable Appx packages exported: {0}" -f $appx.Count)

# 3. Windows FeatureUsage\AppSwitched (Real GUI app usage counts)
$fuPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\FeatureUsage\AppSwitched'
if (Test-Path $fuPath) {
    $props = Get-ItemProperty $fuPath -ErrorAction SilentlyContinue
    $rows = foreach ($p in $props.PSObject.Properties) {
        if ($p.Name -in @('PSPath','PSParentPath','PSChildName','PSDrive','PSProvider')) { continue }
        [PSCustomObject]@{ App = $p.Name; SwitchCount = [int]$p.Value }
    }
    $rows | Sort-Object SwitchCount -Descending | Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDir 'app_usage_switched.csv')
    Write-Host ("AppSwitched telemetry entries exported: {0}" -f $rows.Count)
}

# 4. Startup Commands & Non-Microsoft Services
Get-CimInstance Win32_StartupCommand -ErrorAction SilentlyContinue | Select-Object Name, Command, Location |
    Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDir 'startup_commands.csv')

Get-CimInstance Win32_Service -ErrorAction SilentlyContinue | Where-Object {
    $_.PathName -and $_.PathName -notmatch 'C:\\Windows\\system32|C:\\Windows\\System32|svchost'
} | Select-Object Name, DisplayName, State, StartMode, PathName | Sort-Object State, Name |
    Export-Csv -NoTypeInformation -Encoding UTF8 (Join-Path $OutputDir 'services.csv')

# 5. Docker Summary (if docker CLI is available and running)
if (Get-Command docker -ErrorAction SilentlyContinue) {
    docker system df 2>&1 | Out-File -Encoding UTF8 (Join-Path $OutputDir 'docker_summary.txt')
    docker images --format "{{.ID}}`t{{.Repository}}:{{.Tag}}`t{{.Size}}`t{{.CreatedAt}}" 2>&1 | Out-File -Encoding UTF8 (Join-Path $OutputDir 'docker_images.txt')
    docker ps -a --format "{{.ID}}`t{{.Names}}`t{{.Image}}`t{{.Status}}" 2>&1 | Out-File -Encoding UTF8 (Join-Path $OutputDir 'docker_containers.txt')
    Write-Host "Docker summary, images, and containers exported."
}

# 6. WSL Info (clean UTF-16LE null bytes from wsl.exe) + Pagefile / Drive Overview
$wslRaw = (wsl --list --verbose 2>&1 | Out-String) -replace "`0", ""
$wslReg = Get-ChildItem 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss' -ErrorAction SilentlyContinue | ForEach-Object {
    Get-ItemProperty $_.PSPath | Select-Object DistributionName, BasePath, Version
} | Format-Table -AutoSize | Out-String
($wslRaw + "`r`n=== Lxss Registry ===`r`n" + $wslReg) | Out-File -Encoding UTF8 (Join-Path $OutputDir 'wsl_info.txt')

$pf = Get-CimInstance Win32_PageFileUsage -ErrorAction SilentlyContinue | Select-Object Name, AllocatedBaseSize, CurrentUsage, PeakUsage | Format-Table -AutoSize | Out-String
$drives = Get-PSDrive -PSProvider FileSystem | Select-Object Name,
    @{N='UsedGB';E={[math]::Round($_.Used / 1GB, 2)}},
    @{N='FreeGB';E={[math]::Round($_.Free / 1GB, 2)}},
    @{N='TotalGB';E={[math]::Round(($_.Used + $_.Free) / 1GB, 2)}} | Format-Table -AutoSize | Out-String
($drives + "`r`n=== Pagefile ===`r`n" + $pf) | Out-File -Encoding UTF8 (Join-Path $OutputDir 'system_storage.txt')
Write-Host "System overview and WSL info exported."
