@echo off
setlocal
title Focus Lock - install
cd /d "%~dp0"

if not exist "FocusLock.exe" goto nobuild

set "TARGET=%LOCALAPPDATA%\Programs\FocusLock"
set "KEY=HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\FocusLock"

echo Installing Focus Lock to:
echo    %TARGET%
echo.
taskkill /im FocusLock.exe /f >nul 2>nul
if not exist "%TARGET%" mkdir "%TARGET%"
if not exist "%TARGET%\tools" mkdir "%TARGET%\tools"
copy /y "FocusLock.exe" "%TARGET%\FocusLock.exe" >nul
if errorlevel 1 goto failed
copy /y "tools\*.vbs" "%TARGET%\tools\" >nul
copy /y "Uninstall.bat" "%TARGET%\Uninstall.bat" >nul

cscript //nologo "tools\make-shortcuts.vbs" "%TARGET%\FocusLock.exe"

reg add "%KEY%" /v DisplayName /t REG_SZ /d "Focus Lock" /f >nul
reg add "%KEY%" /v DisplayVersion /t REG_SZ /d "3.1.0" /f >nul
reg add "%KEY%" /v Publisher /t REG_SZ /d "soheil" /f >nul
reg add "%KEY%" /v DisplayIcon /t REG_SZ /d "%TARGET%\FocusLock.exe" /f >nul
reg add "%KEY%" /v InstallLocation /t REG_SZ /d "%TARGET%" /f >nul
reg add "%KEY%" /v UninstallString /t REG_SZ /d "\"%TARGET%\Uninstall.bat\"" /f >nul
reg add "%KEY%" /v NoModify /t REG_DWORD /d 1 /f >nul
reg add "%KEY%" /v NoRepair /t REG_DWORD /d 1 /f >nul

echo.
echo Installed. Focus Lock is now in the Start menu and on the desktop.
echo Remove it any time from Settings - Apps, or with Uninstall.bat
echo.
pause
exit /b 0

:nobuild
echo FocusLock.exe was not found in this folder.
echo Run Build.bat first (it takes about two seconds).
pause
exit /b 1

:failed
echo.
echo Install failed. Close Focus Lock if it is running and try again.
pause
exit /b 1
