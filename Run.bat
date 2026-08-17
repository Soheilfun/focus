@echo off
setlocal
title Focus Lock
cd /d "%~dp0app"

where node >nul 2>nul
if errorlevel 1 goto nonode

if not exist "node_modules" (
  echo First run: installing dependencies...
  call npm install --no-audit --no-fund
  if errorlevel 1 goto failed
)

call npm start
exit /b 0

:nonode
echo Node.js was not found on this computer.
echo Install the LTS version from nodejs.org, then run this file again.
start "" https://nodejs.org/en/download
pause
exit /b 1

:failed
echo.
echo Setup failed. Copy the error text above and send it over.
pause
exit /b 1
