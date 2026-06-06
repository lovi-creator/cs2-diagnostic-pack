# CS2 Diagnostic Pack

CS2 Diagnostic Pack is a small Windows diagnostic collector for Counter-Strike 2 crash troubleshooting. It creates a ZIP report that the PC owner can manually share with a trusted helper.

The tool is designed for consent-based support:

- No remote access software
- No background service
- No game or system setting changes
- No password, browser cookie, browser history, screenshot, or private document collection
- Crash dump files are listed by name and timestamp, but are not copied

## Use Cases

- Collect Windows, GPU driver, DirectX, Steam, and CS2 installation context
- Find recent Windows crash events related to CS2, Steam, GPU drivers, and hardware errors
- Identify common overlay or runtime conflicts such as Discord, NVIDIA/AMD overlays, MSI Afterburner, RivaTuner, Overwolf, OBS, and FACEIT
- Help remote helpers review evidence without requiring unattended remote control

## Requirements

- Windows 10 or Windows 11
- PowerShell 5.1 or newer
- Steam and Counter-Strike 2 installed locally

Administrator rights are optional. Running as administrator can expose more complete Event Viewer records, but the tool still works without it.

## Quick Start

1. Download or clone this repository.
2. On the Windows PC that has CS2 installed, open the folder.
3. Double-click `Run-CS2-Diagnostics.bat`.
4. Type `Y` when prompted.
5. Wait for the script to finish.
6. Share the ZIP file created on the desktop, named like `CS2_Diagnostic_Report_20260606_120000.zip`.

Advanced users can run:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Collect-CS2Diagnostics.ps1
```

For unattended collection in a trusted local context:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Collect-CS2Diagnostics.ps1 -NoPrompt
```

## What It Collects

- Windows version, CPU, RAM, disk free space, and active power plan
- GPU adapter and display driver versions
- Relevant installed apps and active processes
- Relevant Windows services
- Steam library locations and CS2 executable metadata
- Steam CS2 app manifest location and copy
- Recent Steam dump file names and timestamps
- Event Viewer application crash records from the last 14 days
- Event Viewer GPU and hardware records from the last 14 days
- Windows Reliability Monitor records from the last 14 days
- Windows Error Reporting `Report.wer` files related to CS2, Steam, or recent crashes
- DirectX diagnostic output from `dxdiag`

## Privacy Notes

The generated report may contain:

- Local file paths
- Windows username in file paths
- Hardware model names
- Driver versions
- Crash metadata

The generated report should be reviewed by the PC owner before sharing publicly. Do not upload reports to public issue trackers unless you have checked them for personal data.

## Non-Goals

This project does not:

- Repair CS2 automatically
- Change launch options, registry keys, GPU settings, or Steam settings
- Collect memory dumps
- Provide remote control
- Replace normal Windows, Steam, or GPU driver support channels

## Project Status

This is an early utility extracted from real support workflows. The current goal is to keep the collector transparent, auditable, and easy for non-technical users to run.

## Maintainer Workflow

Maintainers use issues to track:

- New crash signature patterns
- Safer collection defaults
- Privacy improvements
- Windows compatibility fixes
- Documentation improvements for non-technical users

## License

MIT License. See [LICENSE](LICENSE).

