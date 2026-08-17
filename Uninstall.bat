@echo off
setlocal
title Focus Lock - uninstall
set "TARGET=%LOCALAPPDATA%\Programs\FocusLock"

echo Removing Focus Lock...
taskkill /im FocusLock.exe /f >nul 2>nul

if exist "%TARGET%\tools\remove-shortcuts.vbs" cscript //nologo "%TARGET%\tools\remove-shortcuts.vbs"
if exist "%~dp0tools\remove-shortcuts.vbs" cscript //nologo "%~dp0tools\remove-shortcuts.vbs"

reg delete "HKCU\Software\Microsoft\Windows\CurrentVersion\Uninstall\FocusLock" /f >nul 2>nul

if exist "%TARGET%\FocusLock.exe" del /q "%TARGET%\FocusLock.exe" >nul 2>nul
if exist "%TARGET%\tools" rmdir /s /q "%TARGET%\tools" >nul 2>nul
rmdir /q "%TARGET%" >nul 2>nul

echo.
echo Done. Focus Lock is uninstalled.
echo Your saved times remain in %APPDATA%\FocusLock
echo If a small Uninstall.bat is left in the folder above, delete it manually.
echo.
pause
exit /b 0
