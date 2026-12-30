# Nuclide: Phase 01, read-only Windows reconnaissance.
# Run in PowerShell as the ordinary user; do not elevate.
Write-Host "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss zzz'), $($MyInvocation.MyCommand.Path)"
$timer = [Diagnostics.Stopwatch]::StartNew()
$step = 0
function New-Step([string]$Title) {
    $script:step++
    Write-Host "`nStep ${script:step}: $Title"
}

New-Step 'Windows identity and host memory (GiB)'
$os = Get-CimInstance Win32_OperatingSystem
if ($os) {
    [pscustomobject]@{
        Host = $env:COMPUTERNAME
        Windows = $os.Caption
        Build = $os.BuildNumber
        RAM_Total_GiB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 2)
        RAM_Free_GiB = [math]::Round($os.FreePhysicalMemory / 1MB, 2)
    } | Format-List
}
Get-Process | Sort-Object WorkingSet64 -Descending |
    Select-Object -First 8 Name, @{N='WorkingSet_MiB';E={[math]::Round($_.WorkingSet64 / 1MB, 0)}} |
    Format-Table -AutoSize

New-Step 'Windows filesystem capacity (GiB)'
Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3' |
    Select-Object DeviceID, FileSystem, @{N='Size_GiB';E={[math]::Round($_.Size / 1GB, 2)}},
    @{N='Free_GiB';E={[math]::Round($_.FreeSpace / 1GB, 2)}} | Format-Table -AutoSize

New-Step 'WSL version, status and registered distributions'
if (Get-Command wsl.exe -ErrorAction SilentlyContinue) {
    wsl.exe --version
    wsl.exe --status
    wsl.exe --list --verbose
} else {
    Write-Host 'wsl.exe not found.'
}

New-Step 'WSL registry storage locations and VHDX file lengths'
$registry = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Lxss'
if (Test-Path -LiteralPath $registry) {
    foreach ($key in Get-ChildItem -LiteralPath $registry) {
        $distro = Get-ItemProperty -LiteralPath $key.PSPath
        if ($distro.DistributionName) {
            Write-Host "Distribution: $($distro.DistributionName)"
            Write-Host "Base path: $($distro.BasePath)"
            if ($distro.BasePath -and (Test-Path -LiteralPath $distro.BasePath)) {
                Get-ChildItem -LiteralPath $distro.BasePath -Filter '*.vhdx' -File |
                    Select-Object Name, @{N='FileLength_GiB';E={[math]::Round($_.Length / 1GB, 2)}} |
                    Format-Table -AutoSize
            }
        }
    }
} else {
    Write-Host 'No Lxss registrations found for the current user.'
}

New-Step 'Existing WSL resource settings (if present)'
$config = Join-Path $env:USERPROFILE '.wslconfig'
if (Test-Path -LiteralPath $config) {
    Get-Content -LiteralPath $config |
        Select-String -Pattern '^\s*(\[wsl2\]|\[experimental\]|memory\s*=|processors\s*=|swap\s*=|autoMemoryReclaim\s*=|sparseVhd\s*=)' |
        ForEach-Object { $_.Line }
} else {
    Write-Host 'No user .wslconfig file found.'
}

$timer.Stop()
Write-Host ('Total elapsed time: {0:mm\:ss} (MM:SS)' -f $timer.Elapsed)
