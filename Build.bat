@echo off
setlocal enabledelayedexpansion
title Focus Lock - build
cd /d "%~dp0"

set "LOG=%~dp0build-log.txt"
> "%LOG%" echo Focus Lock build log
>>"%LOG%" echo folder: %~dp0

echo ==========================================================
echo   Focus Lock - build  (no internet, no Node.js needed)
echo ==========================================================
echo.

set "HERE=%~dp0"
echo !HERE! | find /i "\Temp\" >nul
if not errorlevel 1 (
	echo WARNING: this folder looks like a temporary folder.
	echo If you double-clicked Build.bat inside the ZIP, nothing can be saved.
	echo Extract the ZIP to a real folder first, for example  C:\FocusLock
	echo.
	pause
)

if not exist "src\App.cs" goto nosrc

set "CSC="
for %%d in (Framework64 Framework) do (
	for %%v in (v4.0.30319 v3.5) do (
		if not defined CSC if exist "%WINDIR%\Microsoft.NET\%%d\%%v\csc.exe" set "CSC=%WINDIR%\Microsoft.NET\%%d\%%v\csc.exe"
	)
)
if not defined CSC goto nocsc

echo compiler : !CSC!
>>"%LOG%" echo compiler: !CSC!
echo output   : %~dp0FocusLock.exe
echo.
echo Building, please wait a moment...

if exist "FocusLock.exe" del /q "FocusLock.exe" >nul 2>nul

>>"%LOG%" echo --- attempt 1: with icon ---
"!CSC!" /nologo /target:winexe /platform:anycpu /optimize+ /codepage:65001 /win32icon:assets\FocusLock.ico /out:FocusLock.exe /r:System.dll /r:System.Core.dll /r:System.Drawing.dll /r:System.Windows.Forms.dll src\*.cs >>"%LOG%" 2>&1
if exist "FocusLock.exe" goto done

echo First attempt failed. Trying again without the icon...
>>"%LOG%" echo --- attempt 2: without icon ---
"!CSC!" /nologo /target:winexe /platform:anycpu /codepage:65001 /out:FocusLock.exe /r:System.dll /r:System.Core.dll /r:System.Drawing.dll /r:System.Windows.Forms.dll src\*.cs >>"%LOG%" 2>&1
if exist "FocusLock.exe" goto done

goto failed

:done
echo.
echo ==========================================================
echo   SUCCESS - FocusLock.exe is ready in this folder.
echo ==========================================================
for %%f in ("FocusLock.exe") do echo   size: %%~zf bytes
echo.
echo   Run it now       : double-click FocusLock.exe
echo   Install properly : double-click Install.bat
echo.
start "" "%~dp0"
pause
exit /b 0

:nosrc
echo ERROR: the src folder is missing next to this file.
echo Extract the whole ZIP (keep the folders) and run Build.bat again.
echo.
pause
exit /b 1

:nocsc
echo ERROR: the built-in C# compiler was not found. Looked for:
echo    %WINDIR%\Microsoft.NET\Framework64\v4.0.30319\csc.exe
echo    %WINDIR%\Microsoft.NET\Framework\v4.0.30319\csc.exe
echo.
echo Fix: open "Turn Windows features on or off" and enable
echo      ".NET Framework 4.x Advanced Services", then run Build.bat again.
echo.
dir /b "%WINDIR%\Microsoft.NET\Framework64" >>"%LOG%" 2>&1
dir /b "%WINDIR%\Microsoft.NET\Framework" >>"%LOG%" 2>&1
echo A report was saved as build-log.txt - send it if you need help.
echo.
pause
exit /b 1

:failed
echo.
echo ==========================================================
echo   BUILD FAILED - here is the exact error text:
echo ==========================================================
type "%LOG%"
echo ==========================================================
echo The same text is saved as build-log.txt next to this file.
echo Send build-log.txt back and it will be fixed.
echo.
echo If the log shows no errors but the file is missing, your
echo antivirus may have deleted FocusLock.exe - add this folder
echo to the antivirus exclusions and run Build.bat again.
echo.
pause
exit /b 1
