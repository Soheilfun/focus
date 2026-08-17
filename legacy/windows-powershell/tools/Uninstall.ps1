#Requires -Version 5.1
<# حذف Focus Lock: میانبرها، رکورد رجیستری و پوشهٔ برنامه #>
$ErrorActionPreference = 'SilentlyContinue'

$target    = Join-Path $env:LOCALAPPDATA 'Programs\FocusLock'
$startMenu = Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs\Focus Lock.lnk'
$desktop   = Join-Path ([Environment]::GetFolderPath('Desktop')) 'Focus Lock.lnk'

Remove-Item $startMenu -Force
Remove-Item $desktop -Force
Remove-Item 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Uninstall\FocusLock' -Recurse -Force

Write-Host 'میانبرها و رکورد نصب حذف شد.'
Write-Host "پوشهٔ برنامه حذف می‌شود: $target"

# تنظیمات کاربر (%APPDATA%\FocusLock) دست نمی‌خورد؛ اگر دوباره نصب کنی، زمان‌هایت باقی می‌ماند.
# برای پاک کردن آن: Remove-Item "$env:APPDATA\FocusLock" -Recurse

# پوشه پس از پایان این اسکریپت حذف می‌شود (فایل در حال اجرا قفل است)
$command = '/c timeout /t 2 >nul & rmdir /s /q "' + $target + '"'
Start-Process -FilePath 'cmd.exe' -ArgumentList $command -WindowStyle Hidden

Write-Host 'حذف انجام شد.'
