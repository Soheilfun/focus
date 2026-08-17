@echo off
rem Install Focus Lock for the current user (no admin rights needed).
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\Install.ps1"
pause
