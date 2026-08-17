@echo off
rem Remove Focus Lock (shortcuts, registry entry and program folder).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Uninstall.ps1"
pause
