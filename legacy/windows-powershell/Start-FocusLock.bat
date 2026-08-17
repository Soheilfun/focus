@echo off
rem Run Focus Lock without installing. The welcome screen opens first.
start "" powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0Focus-Lock.ps1"
