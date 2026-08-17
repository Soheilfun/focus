#Requires -Version 5.1
<#
  ساخت یک فایل اجرایی تک‌فایلی: dist\FocusLock.exe
  این اسکریپت ماجول ps2exe را (در صورت نیاز) نصب می‌کند و Focus-Lock.ps1 را
  با آیکون برنامه، بدون پنجرهٔ کنسول و در حالت STA (لازم برای WPF) کامپایل می‌کند.
  اگر Inno Setup هم نصب باشد، فایل نصبی FocusLock-Setup را هم می‌سازد.
#>
param(
    [string]$Version = '1.1.0',
    [switch]$SkipSetup
)

$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root 'dist'
New-Item -ItemType Directory -Path $dist -Force | Out-Null

if (-not (Get-Module -ListAvailable -Name ps2exe)) {
    Write-Host 'ماجول ps2exe پیدا نشد؛ در حال نصب از PowerShell Gallery ...'
    try { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 } catch { }
    if (-not (Get-PackageProvider -Name NuGet -ErrorAction SilentlyContinue)) {
        Install-PackageProvider -Name NuGet -MinimumVersion 2.8.5.201 -Scope CurrentUser -Force | Out-Null
    }
    Install-Module -Name ps2exe -Scope CurrentUser -Force -AllowClobber
}

Import-Module ps2exe -Force

$exe = Join-Path $dist 'FocusLock.exe'
Write-Host "در حال ساخت: $exe"

Invoke-ps2exe `
    -inputFile  (Join-Path $root 'Focus-Lock.ps1') `
    -outputFile $exe `
    -iconFile   (Join-Path $root 'assets\FocusLock.ico') `
    -title       'Focus Lock' `
    -description 'تایمر تمرکز با قفل زمان استراحت' `
    -company     'Focus Lock' `
    -product     'Focus Lock' `
    -copyright   'MIT License' `
    -version     $Version `
    -noConsole -STA -noError

if (-not (Test-Path $exe)) { throw 'ساخت exe ناموفق بود.' }
Write-Host ('فایل اجرایی ساخته شد: {0} کیلوبایت' -f [Math]::Round((Get-Item $exe).Length / 1KB))

if ($SkipSetup) { return }

$iscc = @(
    "${env:ProgramFiles(x86)}\Inno Setup 6\ISCC.exe",
    "$env:ProgramFiles\Inno Setup 6\ISCC.exe"
) | Where-Object { Test-Path $_ } | Select-Object -First 1

if ($iscc) {
    Write-Host 'در حال ساخت فایل نصبی با Inno Setup ...'
    & $iscc (Join-Path $root 'installer\FocusLock.iss')
} else {
    Write-Host 'Inno Setup نصب نیست؛ فقط FocusLock.exe ساخته شد.'
    Write-Host 'برای ساخت فایل نصبی: https://jrsoftware.org/isdl.php'
}
