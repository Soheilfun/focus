#Requires -Version 5.1
<#
  نصب Focus Lock برای کاربر جاری:
  • کپی فایل‌ها در %LOCALAPPDATA%\Programs\FocusLock
  • ساخت میانبر در منوی استارت و دسکتاپ
  • ثبت در فهرست «Apps & features» ویندوز برای حذف آسان
#>
param(
    [switch]$NoDesktopShortcut
)

$ErrorActionPreference = 'Stop'

$appName = 'Focus Lock'
$version = '1.1.0'
$source  = Split-Path -Parent $PSScriptRoot     # پوشهٔ اصلی مخزن
$target  = Join-Path $env:LOCALAPPDATA 'Programs\FocusLock'

Write-Host "نصب $appName در مسیر: $target"

New-Item -ItemType Directory -Path $target -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $target 'assets') -Force | Out-Null
New-Item -ItemType Directory -Path (Join-Path $target 'tools') -Force | Out-Null

Copy-Item (Join-Path $source 'Focus-Lock.ps1')      $target -Force
Copy-Item (Join-Path $source 'Start-FocusLock.bat') $target -Force
Copy-Item (Join-Path $source 'Uninstall.bat')       $target -Force
Copy-Item (Join-Path $source 'tools\Uninstall.ps1') (Join-Path $target 'tools') -Force
foreach ($doc in @('README.fa.md', 'README.md', 'LICENSE')) {
    $docPath = Join-Path $source $doc
    if (Test-Path $docPath) { Copy-Item $docPath $target -Force }
}
$icon = Join-Path $source 'assets\FocusLock.ico'
if (Test-Path $icon) { Copy-Item $icon (Join-Path $target 'assets') -Force }

$iconPath = Join-Path $target 'assets\FocusLock.ico'
$psExe    = Join-Path $env:WINDIR 'System32\WindowsPowerShell\v1.0\powershell.exe'
$appArgs  = '-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "' + (Join-Path $target 'Focus-Lock.ps1') + '"'

function New-AppShortcut {
    param([string]$Path)
    $shell = New-Object -ComObject WScript.Shell
    $link = $shell.CreateShortcut($Path)
    $link.TargetPath       = $psExe
    $link.Arguments        = $appArgs
    $link.WorkingDirectory = $target
    $link.Description      = 'تایمر تمرکز با قفل زمان استراحت'
    if (Test-Path $iconPath) { $link.IconLocation = $iconPath }
    $link.Save()
}

$startMenu = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'
New-AppShortcut (Join-Path $startMenu 'Focus Lock.lnk')
if (-not $NoDesktopShortcut) {
    New-AppShortcut (Join-Path ([Environment]::GetFolderPath('Desktop')) 'Focus Lock.lnk')
}

$regPath = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\FocusLock'
New-Item -Path $regPath -Force | Out-Null
New-ItemProperty -Path $regPath -Name 'DisplayName'     -Value $appName -PropertyType String -Force | Out-Null
New-ItemProperty -Path $regPath -Name 'DisplayVersion'  -Value $version -PropertyType String -Force | Out-Null
New-ItemProperty -Path $regPath -Name 'Publisher'       -Value 'Focus Lock' -PropertyType String -Force | Out-Null
New-ItemProperty -Path $regPath -Name 'InstallLocation' -Value $target -PropertyType String -Force | Out-Null
New-ItemProperty -Path $regPath -Name 'DisplayIcon'     -Value $iconPath -PropertyType String -Force | Out-Null
New-ItemProperty -Path $regPath -Name 'UninstallString' -Value ('"' + (Join-Path $target 'Uninstall.bat') + '"') -PropertyType String -Force | Out-Null
New-ItemProperty -Path $regPath -Name 'NoModify'        -Value 1 -PropertyType DWord -Force | Out-Null
New-ItemProperty -Path $regPath -Name 'NoRepair'        -Value 1 -PropertyType DWord -Force | Out-Null

Write-Host ''
Write-Host "نصب تمام شد. «$appName» را از منوی استارت یا میانبر دسکتاپ اجرا کن."
Write-Host 'برای حذف، فهرست Apps & features ویندوز یا فایل Uninstall.bat.'
