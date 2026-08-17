@echo off
setlocal
title Focus Lock - build Windows installer
cd /d "%~dp0app"

where node >nul 2>nul
if errorlevel 1 goto nonode

echo ============================================
echo  Focus Lock - building the Windows installer
echo ============================================
echo.
echo [1/2] Installing dependencies (first run takes a few minutes)...
call npm install --no-audit --no-fund
if errorlevel 1 goto failed

echo.
echo [2/2] Building installer and portable exe...
call npm run dist
if errorlevel 1 goto failed

echo.
echo Done. Look inside app\dist :
echo    FocusLock-Setup-2.0.0.exe      - installer (Start menu + desktop shortcut)
echo    FocusLock-2.0.0-portable.exe   - single file, no install needed
echo.
start "" "%~dp0app\dist"
pause
exit /b 0

:nonode
echo Node.js was not found on this computer.
echo Install the LTS version from nodejs.org, then run this file again.
start "" https://nodejs.org/en/download
pause
exit /b 1

:failed
echo.
echo Build failed. Copy the error text above and send it over.
pause
exit /b 1
