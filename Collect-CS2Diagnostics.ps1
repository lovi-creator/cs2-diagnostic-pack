[CmdletBinding()]
param(
    [switch]$NoPrompt
)

$Version = "0.1.0"
$ErrorActionPreference = "Continue"
$ProgressPreference = "SilentlyContinue"

function New-SafeDirectory {
    param([Parameter(Mandatory = $true)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) {
        New-Item -ItemType Directory -Path $Path -Force | Out-Null
    }
}

function Write-ErrorLog {
    param(
        [Parameter(Mandatory = $true)][string]$Step,
        [Parameter(Mandatory = $true)][string]$Message
    )
    $line = "[{0}] {1}: {2}" -f (Get-Date -Format "yyyy-MM-dd HH:mm:ss"), $Step, $Message
    Add-Content -LiteralPath $script:ErrorLogPath -Value $line -Encoding UTF8
}

function Save-Text {
    param(
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [Parameter(Mandatory = $true)][scriptblock]$ScriptBlock
    )

    $target = Join-Path $script:ReportRoot $RelativePath
    New-SafeDirectory -Path (Split-Path -Parent $target)

    try {
        & $ScriptBlock | Out-String -Width 300 | Set-Content -LiteralPath $target -Encoding UTF8
    }
    catch {
        Write-ErrorLog -Step $RelativePath -Message $_.Exception.Message
        "ERROR: $($_.Exception.Message)" | Set-Content -LiteralPath $target -Encoding UTF8
    }
}

function Save-Json {
    param(
        [Parameter(Mandatory = $true)][string]$RelativePath,
        [Parameter(Mandatory = $true)][scriptblock]$ScriptBlock
    )

    $target = Join-Path $script:ReportRoot $RelativePath
    New-SafeDirectory -Path (Split-Path -Parent $target)

    try {
        $data = & $ScriptBlock
        $data | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $target -Encoding UTF8
    }
    catch {
        Write-ErrorLog -Step $RelativePath -Message $_.Exception.Message
        @{ error = $_.Exception.Message } | ConvertTo-Json | Set-Content -LiteralPath $target -Encoding UTF8
    }
}

function Get-RegistryValue {
    param(
        [Parameter(Mandatory = $true)][string]$Path,
        [Parameter(Mandatory = $true)][string]$Name
    )

    try {
        if (Test-Path -LiteralPath $Path) {
            return (Get-ItemProperty -LiteralPath $Path -ErrorAction Stop).$Name
        }
    }
    catch {
        return $null
    }

    return $null
}

function Get-SteamRootCandidates {
    $paths = New-Object System.Collections.Generic.List[string]

    $registryPairs = @(
        @{ Path = "HKCU:\Software\Valve\Steam"; Name = "SteamPath" },
        @{ Path = "HKCU:\Software\Valve\Steam"; Name = "InstallPath" },
        @{ Path = "HKLM:\Software\WOW6432Node\Valve\Steam"; Name = "InstallPath" },
        @{ Path = "HKLM:\Software\Valve\Steam"; Name = "InstallPath" }
    )

    foreach ($pair in $registryPairs) {
        $value = Get-RegistryValue -Path $pair.Path -Name $pair.Name
        if ($value) {
            $paths.Add(($value -replace "/", "\"))
        }
    }

    $defaultPaths = @(
        "${env:ProgramFiles(x86)}\Steam",
        "$env:ProgramFiles\Steam"
    )

    foreach ($path in $defaultPaths) {
        if ($path) {
            $paths.Add($path)
        }
    }

    return $paths | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
}

function Get-SteamLibraryCandidates {
    $libraries = New-Object System.Collections.Generic.List[string]
    $steamRoots = Get-SteamRootCandidates

    foreach ($root in $steamRoots) {
        $libraries.Add($root)
        $libraryFile = Join-Path $root "steamapps\libraryfolders.vdf"
        if (Test-Path -LiteralPath $libraryFile) {
            try {
                Get-Content -LiteralPath $libraryFile -ErrorAction Stop | ForEach-Object {
                    if ($_ -match '"path"\s+"(.+)"') {
                        $libraries.Add(($matches[1] -replace "\\\\", "\"))
                    }
                }
            }
            catch {
                Write-ErrorLog -Step "Steam library parse" -Message $_.Exception.Message
            }
        }
    }

    return $libraries | Where-Object { $_ -and (Test-Path -LiteralPath $_) } | Select-Object -Unique
}

function Get-CS2InstallCandidates {
    $candidates = New-Object System.Collections.Generic.List[string]

    foreach ($library in Get-SteamLibraryCandidates) {
        $gameRoot = Join-Path $library "steamapps\common\Counter-Strike Global Offensive"
        $exe = Join-Path $gameRoot "game\bin\win64\cs2.exe"
        if (Test-Path -LiteralPath $exe) {
            $candidates.Add($exe)
        }
    }

    return $candidates | Select-Object -Unique
}

function Get-FileSummary {
    param([Parameter(Mandatory = $true)][string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) {
        return $null
    }

    $item = Get-Item -LiteralPath $Path
    $version = $item.VersionInfo
    [pscustomobject]@{
        Path = $item.FullName
        SizeBytes = $item.Length
        LastWriteTime = $item.LastWriteTime
        ProductVersion = $version.ProductVersion
        FileVersion = $version.FileVersion
    }
}

if (-not $NoPrompt) {
    Write-Host ""
    Write-Host "CS2 Diagnostic Pack $Version"
    Write-Host "This collects system info, GPU driver info, CS2 crash events, Windows Error Reporting entries, and Steam/CS2 file locations."
    Write-Host "It does not collect passwords, browser history, cookies, screenshots, or private documents."
    Write-Host "It does not install remote access software or change system/game settings."
    Write-Host ""
    $answer = Read-Host "Continue? Type Y to continue"
    if ($answer -notin @("Y", "y", "Yes", "yes")) {
        Write-Host "Canceled."
        exit 1
    }
}

$desktop = [Environment]::GetFolderPath("Desktop")
if (-not $desktop) {
    $desktop = $PWD.Path
}

$stamp = Get-Date -Format "yyyyMMdd_HHmmss"
$script:ReportRoot = Join-Path $desktop "CS2_Diagnostic_Report_$stamp"
$script:ErrorLogPath = Join-Path $script:ReportRoot "errors.txt"
New-SafeDirectory -Path $script:ReportRoot
New-SafeDirectory -Path (Join-Path $script:ReportRoot "steam")
New-SafeDirectory -Path (Join-Path $script:ReportRoot "wer_reports")

@"
CS2 Diagnostic Report
Generated: $(Get-Date -Format "yyyy-MM-dd HH:mm:ss")
Collector version: $Version

Privacy:
- This report is meant to be shared manually by the PC owner.
- It does not include passwords, browser cookies, browser history, screenshots, or private documents.
- Windows crash reports may include local file paths and the Windows user profile name.
- Crash dump files are listed but not copied.
"@ | Set-Content -LiteralPath (Join-Path $script:ReportRoot "README.txt") -Encoding UTF8

Save-Text -RelativePath "system\os.txt" -ScriptBlock {
    Get-CimInstance Win32_OperatingSystem |
        Select-Object Caption, Version, BuildNumber, OSArchitecture, InstallDate, LastBootUpTime
}

Save-Text -RelativePath "system\computer.txt" -ScriptBlock {
    Get-CimInstance Win32_ComputerSystem |
        Select-Object Manufacturer, Model, SystemType, TotalPhysicalMemory
}

Save-Text -RelativePath "system\cpu.txt" -ScriptBlock {
    Get-CimInstance Win32_Processor |
        Select-Object Name, NumberOfCores, NumberOfLogicalProcessors, MaxClockSpeed
}

Save-Text -RelativePath "system\memory.txt" -ScriptBlock {
    Get-CimInstance Win32_PhysicalMemory |
        Select-Object Manufacturer, PartNumber, Capacity, Speed, ConfiguredClockSpeed
}

Save-Text -RelativePath "system\disk.txt" -ScriptBlock {
    Get-CimInstance Win32_LogicalDisk -Filter "DriveType=3" |
        Select-Object DeviceID, VolumeName, FileSystem, Size, FreeSpace
}

Save-Text -RelativePath "system\power_plan.txt" -ScriptBlock {
    powercfg /getactivescheme
}

Save-Text -RelativePath "gpu\video_controllers.txt" -ScriptBlock {
    Get-CimInstance Win32_VideoController |
        Select-Object Name, VideoProcessor, AdapterRAM, DriverVersion, DriverDate, CurrentHorizontalResolution, CurrentVerticalResolution, CurrentRefreshRate
}

Save-Text -RelativePath "gpu\display_drivers.txt" -ScriptBlock {
    Get-CimInstance Win32_PnPSignedDriver |
        Where-Object { $_.DeviceClass -eq "DISPLAY" } |
        Select-Object DeviceName, Manufacturer, DriverProviderName, DriverVersion, DriverDate, InfName
}

Save-Text -RelativePath "runtime\relevant_installed_apps.txt" -ScriptBlock {
    $uninstallRoots = @(
        "HKLM:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*",
        "HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\*"
    )

    Get-ItemProperty $uninstallRoots -ErrorAction SilentlyContinue |
        Where-Object {
            $_.DisplayName -match "Visual C\+\+|DirectX|Steam|Counter-Strike|NVIDIA|AMD Software|Intel.*Graphics|MSI Afterburner|RivaTuner|Overwolf|FACEIT|OBS Studio|Discord"
        } |
        Select-Object DisplayName, DisplayVersion, Publisher, InstallDate |
        Sort-Object DisplayName
}

Save-Text -RelativePath "runtime\relevant_processes.txt" -ScriptBlock {
    $pattern = "discord|steam|gameoverlayui|nvidia|nvcontainer|amd|radeon|rtss|afterburner|overwolf|obs|faceit|vgtray|vanguard|medal|outplayed"
    Get-Process |
        Where-Object { $_.ProcessName -match $pattern } |
        Select-Object ProcessName, Id, CPU, WorkingSet64, StartTime -ErrorAction SilentlyContinue |
        Sort-Object ProcessName
}

Save-Text -RelativePath "runtime\relevant_services.txt" -ScriptBlock {
    Get-Service |
        Where-Object { $_.DisplayName -match "NVIDIA|AMD|Intel.*Graphics|FACEIT|Vanguard|BattlEye|Easy Anti|Steam" -or $_.Name -match "nv|amd|faceit|vgc|steam" } |
        Select-Object Name, DisplayName, Status, StartType |
        Sort-Object DisplayName
}

Save-Json -RelativePath "steam\steam_paths.json" -ScriptBlock {
    [pscustomobject]@{
        SteamRoots = @(Get-SteamRootCandidates)
        SteamLibraries = @(Get-SteamLibraryCandidates)
        CS2Executables = @(Get-CS2InstallCandidates)
    }
}

Save-Text -RelativePath "steam\cs2_file_info.txt" -ScriptBlock {
    $files = Get-CS2InstallCandidates
    if (-not $files) {
        "No CS2 executable found in detected Steam libraries."
    }
    foreach ($file in $files) {
        Get-FileSummary -Path $file
    }
}

Save-Text -RelativePath "steam\appmanifest_730_locations.txt" -ScriptBlock {
    foreach ($library in Get-SteamLibraryCandidates) {
        $manifest = Join-Path $library "steamapps\appmanifest_730.acf"
        if (Test-Path -LiteralPath $manifest) {
            Get-Item -LiteralPath $manifest | Select-Object FullName, Length, LastWriteTime
        }
    }
}

foreach ($library in Get-SteamLibraryCandidates) {
    $manifest = Join-Path $library "steamapps\appmanifest_730.acf"
    if (Test-Path -LiteralPath $manifest) {
        try {
            $safeName = ($library -replace "[:\\\/]+", "_").Trim("_")
            Copy-Item -LiteralPath $manifest -Destination (Join-Path $script:ReportRoot "steam\appmanifest_730_$safeName.acf") -Force
        }
        catch {
            Write-ErrorLog -Step "Copy appmanifest_730.acf" -Message $_.Exception.Message
        }
    }
}

Save-Text -RelativePath "steam\recent_steam_dumps_list.txt" -ScriptBlock {
    foreach ($steamRoot in Get-SteamRootCandidates) {
        $dumpRoot = Join-Path $steamRoot "dumps"
        if (Test-Path -LiteralPath $dumpRoot) {
            Get-ChildItem -LiteralPath $dumpRoot -File -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -match "cs2|counter|steam" -or $_.LastWriteTime -gt (Get-Date).AddDays(-14) } |
                Sort-Object LastWriteTime -Descending |
                Select-Object FullName, Length, LastWriteTime -First 50
        }
    }
}

Save-Text -RelativePath "events\application_crashes_last_14_days.txt" -ScriptBlock {
    $start = (Get-Date).AddDays(-14)
    Get-WinEvent -FilterHashtable @{ LogName = "Application"; StartTime = $start } -ErrorAction Stop |
        Where-Object {
            $_.ProviderName -match "Application Error|Windows Error Reporting|Application Hang" -or
            $_.Message -match "cs2|counter-strike|counter strike|appcrash|steam"
        } |
        Select-Object TimeCreated, Id, LevelDisplayName, ProviderName,
            @{ Name = "Message"; Expression = { ($_.Message -replace "`r?`n", " ") } } |
        Sort-Object TimeCreated -Descending |
        Select-Object -First 200
}

Save-Text -RelativePath "events\system_gpu_hardware_last_14_days.txt" -ScriptBlock {
    $start = (Get-Date).AddDays(-14)
    Get-WinEvent -FilterHashtable @{ LogName = "System"; StartTime = $start } -ErrorAction Stop |
        Where-Object {
            $_.ProviderName -match "Display|nvlddmkm|amdwddmg|igfx|WHEA-Logger|Kernel-Power" -or
            $_.Message -match "display driver|nvlddmkm|amdwddmg|igdkmd|hardware error|LiveKernelEvent"
        } |
        Select-Object TimeCreated, Id, LevelDisplayName, ProviderName,
            @{ Name = "Message"; Expression = { ($_.Message -replace "`r?`n", " ") } } |
        Sort-Object TimeCreated -Descending |
        Select-Object -First 200
}

Save-Text -RelativePath "events\reliability_records_last_14_days.txt" -ScriptBlock {
    $cutoff = (Get-Date).AddDays(-14)
    Get-CimInstance -Namespace root\cimv2 -ClassName Win32_ReliabilityRecords -ErrorAction Stop |
        Where-Object {
            $_.TimeGenerated -gt $cutoff -and
            ($_.SourceName -match "cs2|counter|steam|windows error reporting|application error" -or $_.Message -match "cs2|counter|steam")
        } |
        Select-Object TimeGenerated, SourceName, EventIdentifier, ProductName, Message |
        Sort-Object TimeGenerated -Descending |
        Select-Object -First 200
}

$werRoots = @(
    "$env:ProgramData\Microsoft\Windows\WER\ReportArchive",
    "$env:ProgramData\Microsoft\Windows\WER\ReportQueue",
    "$env:LOCALAPPDATA\Microsoft\Windows\WER\ReportArchive",
    "$env:LOCALAPPDATA\Microsoft\Windows\WER\ReportQueue"
) | Where-Object { $_ -and (Test-Path -LiteralPath $_) }

Save-Text -RelativePath "wer_reports\wer_report_locations.txt" -ScriptBlock {
    foreach ($root in $werRoots) {
        Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match "cs2|counter|steam" -or $_.LastWriteTime -gt (Get-Date).AddDays(-14) } |
            Sort-Object LastWriteTime -Descending |
            Select-Object FullName, LastWriteTime -First 100
    }
}

$copiedWerCount = 0
foreach ($root in $werRoots) {
    try {
        $reports = Get-ChildItem -LiteralPath $root -Recurse -Filter "Report.wer" -File -ErrorAction SilentlyContinue |
            Where-Object { $_.FullName -match "cs2|counter|steam" -or $_.LastWriteTime -gt (Get-Date).AddDays(-14) } |
            Sort-Object LastWriteTime -Descending |
            Select-Object -First 25

        foreach ($report in $reports) {
            $copiedWerCount++
            $destination = Join-Path $script:ReportRoot ("wer_reports\Report_{0:000}_{1}" -f $copiedWerCount, $report.Directory.Name)
            New-SafeDirectory -Path $destination
            Copy-Item -LiteralPath $report.FullName -Destination (Join-Path $destination "Report.wer") -Force
        }
    }
    catch {
        Write-ErrorLog -Step "Copy WER reports" -Message $_.Exception.Message
    }
}

$dxdiagPath = Join-Path $script:ReportRoot "dxdiag.txt"
try {
    $dxdiagExe = Join-Path $env:WINDIR "System32\dxdiag.exe"
    if (Test-Path -LiteralPath $dxdiagExe) {
        $process = Start-Process -FilePath $dxdiagExe -ArgumentList "/whql:off", "/t", "`"$dxdiagPath`"" -PassThru -WindowStyle Hidden
        $process.WaitForExit(90000) | Out-Null
        Start-Sleep -Seconds 2
    }
    else {
        "dxdiag.exe not found." | Set-Content -LiteralPath $dxdiagPath -Encoding UTF8
    }
}
catch {
    Write-ErrorLog -Step "dxdiag" -Message $_.Exception.Message
    "ERROR: $($_.Exception.Message)" | Set-Content -LiteralPath $dxdiagPath -Encoding UTF8
}

Save-Text -RelativePath "summary_next_steps.txt" -ScriptBlock {
    @"
Send the ZIP file to the helper for analysis.

Useful extra screenshots if the crash still happens:
1. Steam CS2 launch options screen.
2. Any error popup shown when CS2 crashes.
3. Windows Settings > System > Display > Advanced display.
4. GPU control panel driver version page.

Common quick checks to try after report collection:
1. Steam > CS2 > Properties > Installed Files > Verify integrity of game files.
2. Temporarily disable overlays: Discord, Steam Overlay, NVIDIA/AMD overlay, MSI Afterburner, RivaTuner, Overwolf.
3. Update or clean reinstall GPU driver.
4. Remove unusual CS2 launch options.
"@
}

$zipPath = "$script:ReportRoot.zip"
try {
    if (Test-Path -LiteralPath $zipPath) {
        Remove-Item -LiteralPath $zipPath -Force
    }
    Compress-Archive -Path (Join-Path $script:ReportRoot "*") -DestinationPath $zipPath -Force
}
catch {
    Write-ErrorLog -Step "Compress report" -Message $_.Exception.Message
}

Write-Host ""
Write-Host "Done."
Write-Host "Report folder: $script:ReportRoot"
if (Test-Path -LiteralPath $zipPath) {
    Write-Host "ZIP file: $zipPath"
}
else {
    Write-Host "ZIP creation failed. Send the report folder instead."
}
