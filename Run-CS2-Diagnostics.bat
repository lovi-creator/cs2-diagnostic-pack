@echo off
setlocal
cd /d "%~dp0"

echo CS2 Diagnostic Pack
echo This tool collects crash and system diagnostics only.
echo It does not install remote control software or change game settings.
echo.

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0Collect-CS2Diagnostics.ps1"

echo.
pause
