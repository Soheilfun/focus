@echo off
rem Build a single-file FocusLock.exe into the dist folder (and the setup, if Inno Setup is installed).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Build-Exe.ps1"
pause
