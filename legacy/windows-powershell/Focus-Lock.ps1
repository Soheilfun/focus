#Requires -Version 5.1
<#
  Focus Lock — تایمر تمرکز برای ویندوز

  منطق برنامه:
  • زمان کار      → کامپیوتر کاملاً آزاد است؛ فقط یک کارت کوچک روی صفحه می‌ماند.
  • زمان استراحت → کل صفحه قفل می‌شود تا از پشت کامپیوتر بلند شوی.

  تنظیمات در مسیر %APPDATA%\FocusLock\settings.json ذخیره می‌شود.
#>
[CmdletBinding()]
param(
    [int]$Work = 0,             # دقیقهٔ کار (۰ = از تنظیمات ذخیره‌شده بخوان)
    [int]$Break = 0,            # دقیقهٔ استراحت کوتاه
    [int]$LongBreak = 0,        # دقیقهٔ استراحت بلند
    [int]$Cycles = 0,           # تعداد دوره‌های کار
    [switch]$Start,             # بدون نمایش صفحهٔ خوش‌آمد، مستقیم شروع کن
    [string]$Unlock = 'unlock', # تایپ این عبارت = بستن کامل برنامه
    [string]$SkipWord = 'skip'  # تایپ این عبارت در قفل = رد کردن استراحت
)

$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName PresentationFramework
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase

# ============================================================== native helpers
$nativeSource = @'
using System;
using System.Runtime.InteropServices;

public static class FocusLockNative
{
    [DllImport("user32.dll", CharSet = CharSet.Auto, SetLastError = true)]
    private static extern IntPtr FindWindow(string lpClassName, string lpWindowName);

    [DllImport("user32.dll")]
    private static extern bool ShowWindow(IntPtr hWnd, int nCmdShow);

    [DllImport("user32.dll")]
    private static extern short GetAsyncKeyState(int vKey);

    [DllImport("user32.dll", SetLastError = true)]
    private static extern IntPtr SetWindowsHookEx(int idHook, HookProc lpfn, IntPtr hMod, uint dwThreadId);

    [DllImport("user32.dll", SetLastError = true)]
    private static extern bool UnhookWindowsHookEx(IntPtr hhk);

    [DllImport("user32.dll")]
    private static extern IntPtr CallNextHookEx(IntPtr hhk, int nCode, IntPtr wParam, IntPtr lParam);

    [DllImport("kernel32.dll", CharSet = CharSet.Auto)]
    private static extern IntPtr GetModuleHandle(string lpModuleName);

    private delegate IntPtr HookProc(int nCode, IntPtr wParam, IntPtr lParam);

    [StructLayout(LayoutKind.Sequential)]
    private struct KbdHookStruct
    {
        public uint vkCode;
        public uint scanCode;
        public uint flags;
        public uint time;
        public IntPtr dwExtraInfo;
    }

    private const int WH_KEYBOARD_LL = 13;
    private static IntPtr _hook = IntPtr.Zero;
    private static HookProc _proc = Callback;

    // فقط در زمان استراحت true می‌شود
    public static bool Blocking = false;

    public static void SetTaskbar(bool visible)
    {
        int cmd = visible ? 5 : 0; // SW_SHOW / SW_HIDE
        IntPtr tray = FindWindow("Shell_TrayWnd", null);
        if (tray != IntPtr.Zero) { ShowWindow(tray, cmd); }
        IntPtr start = FindWindow("Button", "Start");
        if (start != IntPtr.Zero) { ShowWindow(start, cmd); }
    }

    public static bool InstallHook()
    {
        if (_hook == IntPtr.Zero)
        {
            _hook = SetWindowsHookEx(WH_KEYBOARD_LL, _proc, GetModuleHandle(null), 0);
        }
        return _hook != IntPtr.Zero;
    }

    public static void RemoveHook()
    {
        if (_hook != IntPtr.Zero)
        {
            UnhookWindowsHookEx(_hook);
            _hook = IntPtr.Zero;
        }
    }

    private static IntPtr Callback(int nCode, IntPtr wParam, IntPtr lParam)
    {
        if (nCode >= 0 && Blocking)
        {
            KbdHookStruct data = (KbdHookStruct)Marshal.PtrToStructure(lParam, typeof(KbdHookStruct));
            int vk = (int)data.vkCode;
            bool alt = (GetAsyncKeyState(0x12) & 0x8000) != 0;   // VK_MENU
            bool ctrl = (GetAsyncKeyState(0x11) & 0x8000) != 0;  // VK_CONTROL

            if (vk == 0x5B || vk == 0x5C) { return (IntPtr)1; }        // Windows keys
            if (vk == 0x09 && alt) { return (IntPtr)1; }               // Alt+Tab
            if (vk == 0x1B && (alt || ctrl)) { return (IntPtr)1; }     // Alt+Esc / Ctrl+Esc
            if (vk == 0x73 && alt) { return (IntPtr)1; }               // Alt+F4
            if (vk == 0x2C) { return (IntPtr)1; }                      // PrintScreen
        }
        return CallNextHookEx(_hook, nCode, wParam, lParam);
    }
}
'@

if (-not ('FocusLockNative' -as [type])) {
    Add-Type -TypeDefinition $nativeSource -Language CSharp
}

# ======================================================================== XAML
[xml]$xaml = @'
<Window xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"
        xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"
        Title="Focus Lock" WindowStyle="None" ResizeMode="NoResize"
        AllowsTransparency="True" Background="Transparent" ShowInTaskbar="True"
        Topmost="True" FlowDirection="RightToLeft" FontFamily="Segoe UI"
        SnapsToDevicePixels="True">

  <Window.Resources>
    <Style x:Key="AccentButton" TargetType="Button">
      <Setter Property="Foreground" Value="White" />
      <Setter Property="FontSize" Value="15" />
      <Setter Property="FontWeight" Value="SemiBold" />
      <Setter Property="Cursor" Value="Hand" />
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" CornerRadius="11" Background="#2783DE" Padding="14,11">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#3E95EA" />
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="ChipButton" TargetType="Button">
      <Setter Property="Foreground" Value="#DEFFFFFF" />
      <Setter Property="FontSize" Value="13" />
      <Setter Property="Cursor" Value="Hand" />
      <Setter Property="Margin" Value="0,0,8,0" />
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" CornerRadius="9" Background="#16FFFFFF" BorderBrush="#26FFFFFF"
                    BorderThickness="1" Padding="11,7">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#28FFFFFF" />
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="GhostButton" TargetType="Button">
      <Setter Property="Foreground" Value="#9AFFFFFF" />
      <Setter Property="FontSize" Value="14" />
      <Setter Property="Cursor" Value="Hand" />
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="Button">
            <Border x:Name="bd" CornerRadius="8" Background="Transparent" Padding="7,3">
              <ContentPresenter HorizontalAlignment="Center" VerticalAlignment="Center" />
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsMouseOver" Value="True">
                <Setter TargetName="bd" Property="Background" Value="#1FFFFFFF" />
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="NumBox" TargetType="TextBox">
      <Setter Property="Foreground" Value="White" />
      <Setter Property="FontSize" Value="18" />
      <Setter Property="FontWeight" Value="SemiBold" />
      <Setter Property="CaretBrush" Value="White" />
      <Setter Property="TextAlignment" Value="Center" />
      <Setter Property="MaxLength" Value="3" />
      <Setter Property="FlowDirection" Value="LeftToRight" />
      <Setter Property="Template">
        <Setter.Value>
          <ControlTemplate TargetType="TextBox">
            <Border x:Name="bd" CornerRadius="10" Background="#1C1C1C" BorderBrush="#30FFFFFF"
                    BorderThickness="1" Padding="8,9">
              <ScrollViewer x:Name="PART_ContentHost" />
            </Border>
            <ControlTemplate.Triggers>
              <Trigger Property="IsKeyboardFocused" Value="True">
                <Setter TargetName="bd" Property="BorderBrush" Value="#2783DE" />
              </Trigger>
            </ControlTemplate.Triggers>
          </ControlTemplate>
        </Setter.Value>
      </Setter>
    </Style>

    <Style x:Key="FieldLabel" TargetType="TextBlock">
      <Setter Property="FontSize" Value="12" />
      <Setter Property="Foreground" Value="#A8FFFFFF" />
      <Setter Property="Margin" Value="0,0,0,6" />
    </Style>
  </Window.Resources>

  <Grid>

    <!-- ==================== ۱) صفحهٔ خوش‌آمد و تنظیمات ==================== -->
    <Border x:Name="SetupPanel" Margin="14" CornerRadius="18" Padding="26,22,26,24"
            Background="#FA1E1E1E" BorderBrush="#2BFFFFFF" BorderThickness="1">
      <Border.Effect>
        <DropShadowEffect BlurRadius="26" ShadowDepth="4" Opacity="0.5" Color="#000000" />
      </Border.Effect>
      <StackPanel>
        <Grid>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right">
            <TextBlock Text="⏱" FontSize="20" Margin="0,0,8,0" VerticalAlignment="Center" />
            <TextBlock Text="تایمر تمرکز" FontSize="20" FontWeight="Bold" Foreground="White"
                       VerticalAlignment="Center" />
          </StackPanel>
          <Button x:Name="CloseBtn" Content="✕" Style="{StaticResource GhostButton}"
                  HorizontalAlignment="Left" VerticalAlignment="Top" ToolTip="بستن برنامه" />
        </Grid>

        <TextBlock Margin="0,10,0,20" FontSize="13" Foreground="#A8FFFFFF" TextWrapping="Wrap"
                   Text="زمان‌ها را تنظیم کن و دکمهٔ شروع را بزن. در زمان کار، کامپیوتر آزاد است و فقط یک کارت کوچک روی صفحه می‌ماند؛ در زمان استراحت، صفحه قفل می‌شود." />

        <TextBlock Text="پیش‌تنظیم‌ها" Style="{StaticResource FieldLabel}" />
        <StackPanel x:Name="Presets" Orientation="Horizontal" Margin="0,2,0,18" />

        <Grid>
          <Grid.ColumnDefinitions>
            <ColumnDefinition Width="*" />
            <ColumnDefinition Width="14" />
            <ColumnDefinition Width="*" />
          </Grid.ColumnDefinitions>
          <Grid.RowDefinitions>
            <RowDefinition Height="Auto" />
            <RowDefinition Height="14" />
            <RowDefinition Height="Auto" />
          </Grid.RowDefinitions>

          <StackPanel Grid.Row="0" Grid.Column="0">
            <TextBlock Text="زمان کار (دقیقه)" Style="{StaticResource FieldLabel}" />
            <TextBox x:Name="WorkBox" Style="{StaticResource NumBox}" Text="30" />
          </StackPanel>

          <StackPanel Grid.Row="0" Grid.Column="2">
            <TextBlock Text="استراحت کوتاه (دقیقه)" Style="{StaticResource FieldLabel}" />
            <TextBox x:Name="BreakBox" Style="{StaticResource NumBox}" Text="5" />
          </StackPanel>

          <StackPanel Grid.Row="2" Grid.Column="0">
            <TextBlock Text="استراحت بلند (دقیقه)" Style="{StaticResource FieldLabel}" />
            <TextBox x:Name="LongBox" Style="{StaticResource NumBox}" Text="20" />
          </StackPanel>

          <StackPanel Grid.Row="2" Grid.Column="2">
            <TextBlock Text="تعداد دوره‌ها" Style="{StaticResource FieldLabel}" />
            <TextBox x:Name="CyclesBox" Style="{StaticResource NumBox}" Text="4" />
          </StackPanel>
        </Grid>

        <TextBlock x:Name="SetupError" FontSize="12" Foreground="#E8836F" Margin="0,12,0,0"
                   Visibility="Collapsed" TextWrapping="Wrap" Text="" />

        <Button x:Name="StartBtn" Content="شروع تمرکز" Style="{StaticResource AccentButton}"
                Margin="0,20,0,0" />

        <TextBlock Margin="0,14,0,0" FontSize="11" Foreground="#7AFFFFFF" TextWrapping="Wrap"
                   Text="در زمان کار، کلید Space یا دکمهٔ ⏸ تایمر را موقتاً متوقف می‌کند. در زمان استراحت، تایپ کردن skip استراحت را رد می‌کند و تایپ کردن unlock برنامه را می‌بندد." />
      </StackPanel>
    </Border>

    <!-- ==================== ۲) کارت کوچک زمان کار ==================== -->
    <Border x:Name="WidgetPanel" Margin="12" CornerRadius="14" Padding="16,12,16,14"
            Background="#F5202020" BorderBrush="#2BFFFFFF" BorderThickness="1" Visibility="Collapsed">
      <Border.Effect>
        <DropShadowEffect BlurRadius="20" ShadowDepth="3" Opacity="0.45" Color="#000000" />
      </Border.Effect>
      <StackPanel>
        <Grid>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Right" VerticalAlignment="Center">
            <Ellipse x:Name="WDot" Width="8" Height="8" Fill="#5E9FE8" VerticalAlignment="Center" Margin="0,0,8,0" />
            <TextBlock x:Name="WPhase" Text="زمان کار" FontSize="13" FontWeight="SemiBold" Foreground="#F2FFFFFF" />
          </StackPanel>
          <StackPanel Orientation="Horizontal" HorizontalAlignment="Left" VerticalAlignment="Center">
            <StackPanel x:Name="WDots" Orientation="Horizontal" VerticalAlignment="Center" Margin="0,0,6,0" />
            <Button x:Name="PauseBtn" Content="⏸" Style="{StaticResource GhostButton}" FontSize="14"
                    ToolTip="توقف موقت (Space)" Margin="0,0,2,0" />
            <Button x:Name="GearBtn" Content="⚙" Style="{StaticResource GhostButton}" FontSize="15"
                    ToolTip="تغییر زمان‌ها" />
          </StackPanel>
        </Grid>

        <TextBlock x:Name="WClock" Text="30:00" FontSize="42" FontWeight="Bold" Foreground="White"
                   FlowDirection="LeftToRight" HorizontalAlignment="Center" Margin="0,6,0,10" />

        <Border x:Name="WTrack" Height="4" CornerRadius="2" Background="#24FFFFFF">
          <Border x:Name="WBar" Width="0" Height="4" CornerRadius="2" Background="#5E9FE8" HorizontalAlignment="Right" />
        </Border>

        <TextBlock x:Name="WHint" FontSize="11" Foreground="#80FFFFFF" HorizontalAlignment="Center"
                   Margin="0,10,0,0" Text="برای جابه‌جایی، کارت را بکش" />
      </StackPanel>
    </Border>

    <!-- ==================== ۳) قفل زمان استراحت ==================== -->
    <Grid x:Name="LockPanel" Visibility="Collapsed">
      <Grid.Background>
        <RadialGradientBrush GradientOrigin="0.5,0.35" Center="0.5,0.35" RadiusX="0.85" RadiusY="0.9">
          <GradientStop Color="#FF163325" Offset="0" />
          <GradientStop Color="#FF0C1712" Offset="1" />
        </RadialGradientBrush>
      </Grid.Background>

      <StackPanel VerticalAlignment="Center" HorizontalAlignment="Center">
        <Border Background="#2472BC8F" CornerRadius="20" Padding="16,7" HorizontalAlignment="Center">
          <StackPanel Orientation="Horizontal">
            <Ellipse Width="9" Height="9" Fill="#72BC8F" VerticalAlignment="Center" Margin="0,0,9,0" />
            <TextBlock x:Name="LPhase" Text="استراحت کوتاه" FontSize="17" FontWeight="SemiBold" Foreground="#8FD3AC" />
          </StackPanel>
        </Border>

        <TextBlock x:Name="LClock" Text="05:00" FontSize="128" FontWeight="Bold" Foreground="White"
                   FlowDirection="LeftToRight" HorizontalAlignment="Center" Margin="0,14,0,6" />

        <Border x:Name="LTrack" Width="460" Height="6" CornerRadius="3" Background="#26FFFFFF" HorizontalAlignment="Center">
          <Border x:Name="LBar" Width="0" Height="6" CornerRadius="3" Background="#72BC8F" HorizontalAlignment="Right" />
        </Border>

        <StackPanel x:Name="LDots" Orientation="Horizontal" HorizontalAlignment="Center" Margin="0,22,0,0" />

        <TextBlock x:Name="LMsg" FontSize="19" Foreground="#B8FFFFFF" TextAlignment="Center"
                   HorizontalAlignment="Center" Margin="0,30,0,0"
                   Text="از پشت کامپیوتر بلند شو، آب بخور و به چشم‌هایت استراحت بده." />

        <TextBlock x:Name="LHint" FontSize="13" Foreground="#6FFFFFFF" TextAlignment="Center"
                   HorizontalAlignment="Center" Margin="0,12,0,0" Text="" />
      </StackPanel>
    </Grid>

  </Grid>
</Window>
'@

$reader = New-Object System.Xml.XmlNodeReader $xaml
$win = [Windows.Markup.XamlReader]::Load($reader)

$setup      = $win.FindName('SetupPanel')
$presetsBox = $win.FindName('Presets')
$workBox    = $win.FindName('WorkBox')
$breakBox   = $win.FindName('BreakBox')
$longBox    = $win.FindName('LongBox')
$cyclesBox  = $win.FindName('CyclesBox')
$setupError = $win.FindName('SetupError')
$startBtn   = $win.FindName('StartBtn')
$closeBtn   = $win.FindName('CloseBtn')

$widget = $win.FindName('WidgetPanel')
$wDot   = $win.FindName('WDot')
$wPhase = $win.FindName('WPhase')
$wClock = $win.FindName('WClock')
$wDots  = $win.FindName('WDots')
$wTrack = $win.FindName('WTrack')
$wBar   = $win.FindName('WBar')
$wHint  = $win.FindName('WHint')
$gearBtn  = $win.FindName('GearBtn')
$pauseBtn = $win.FindName('PauseBtn')

$lockUi = $win.FindName('LockPanel')
$lPhase = $win.FindName('LPhase')
$lClock = $win.FindName('LClock')
$lTrack = $win.FindName('LTrack')
$lBar   = $win.FindName('LBar')
$lDots  = $win.FindName('LDots')
$lHint  = $win.FindName('LHint')

# ======================================================================= state
$ACCENT_WORK = '#FF5E9FE8'
$ACCENT_REST = '#FF72BC8F'
$DOT_IDLE    = '#33FFFFFF'

$script:view       = 'setup'   # setup | work | rest
$script:phase      = 'work'    # work | rest | longrest
$script:cycle      = 1
$script:locked     = $false
$script:total      = 0
$script:endAt      = Get-Date
$script:typed      = ''
$script:allowClose = $false
$script:paused     = $false
$script:pausedLeft = [TimeSpan]::Zero

$script:workMin  = 30
$script:breakMin = 5
$script:longMin  = 20
$script:cycles   = 4

$settingsDir  = Join-Path $env:APPDATA 'FocusLock'
$settingsPath = Join-Path $settingsDir 'settings.json'

function Load-Settings {
    if (Test-Path $settingsPath) {
        try {
            $data = Get-Content -Path $settingsPath -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($data.work)      { $script:workMin  = [int]$data.work }
            if ($data.break)     { $script:breakMin = [int]$data.break }
            if ($data.longBreak) { $script:longMin  = [int]$data.longBreak }
            if ($data.cycles)    { $script:cycles   = [int]$data.cycles }
        } catch { }
    }
    # پارامترهای خط فرمان بر تنظیمات ذخیره‌شده اولویت دارند
    if ($Work -gt 0)      { $script:workMin  = $Work }
    if ($Break -gt 0)     { $script:breakMin = $Break }
    if ($LongBreak -gt 0) { $script:longMin  = $LongBreak }
    if ($Cycles -gt 0)    { $script:cycles   = $Cycles }
}

function Save-Settings {
    try {
        if (-not (Test-Path $settingsDir)) {
            New-Item -ItemType Directory -Path $settingsDir -Force | Out-Null
        }
        $obj = [ordered]@{
            work      = $script:workMin
            break     = $script:breakMin
            longBreak = $script:longMin
            cycles    = $script:cycles
        }
        ($obj | ConvertTo-Json) | Set-Content -Path $settingsPath -Encoding UTF8
    } catch { }
}

function Play-Chime {
    try { [System.Media.SystemSounds]::Exclamation.Play() } catch { }
}

function Phase-Minutes([string]$p) {
    switch ($p) {
        'work'     { return $script:workMin }
        'rest'     { return $script:breakMin }
        'longrest' { return $script:longMin }
    }
    return $script:breakMin
}

function Phase-Label([string]$p) {
    switch ($p) {
        'work'     { return 'زمان کار' }
        'rest'     { return 'استراحت کوتاه' }
        'longrest' { return 'استراحت بلند' }
    }
    return ''
}

# ارقام فارسی برای متن‌های فارسی
function To-Persian([int]$n) {
    $map = @('۰','۱','۲','۳','۴','۵','۶','۷','۸','۹')
    $out = ''
    foreach ($ch in ([string]$n).ToCharArray()) {
        if ($ch -match '[0-9]') { $out += $map[[int]::Parse($ch)] } else { $out += $ch }
    }
    return $out
}

function Build-Dots {
    param($panel, [double]$size)
    $panel.Children.Clear()
    for ($i = 1; $i -le $script:cycles; $i++) {
        $dot = New-Object System.Windows.Shapes.Ellipse
        $dot.Width  = $size
        $dot.Height = $size
        $dot.Margin = '3,0,3,0'
        $dot.Fill   = $DOT_IDLE
        $panel.Children.Add($dot) | Out-Null
    }
}

function Update-Dots {
    $accent = if ($script:locked) { $ACCENT_REST } else { $ACCENT_WORK }
    foreach ($panel in @($wDots, $lDots)) {
        for ($i = 0; $i -lt $panel.Children.Count; $i++) {
            $dot = $panel.Children[$i]
            if (($i + 1) -lt $script:cycle) {
                $dot.Fill = $accent
                $dot.Opacity = 0.55
            } elseif (($i + 1) -eq $script:cycle) {
                $dot.Fill = $accent
                $dot.Opacity = 1.0
            } else {
                $dot.Fill = $DOT_IDLE
                $dot.Opacity = 1.0
            }
        }
    }
}

# ------------------------------------------------------- توقف موقت (پاز)
function Set-PauseVisual {
    $cycleText = "دورهٔ $(To-Persian $script:cycle) از $(To-Persian $script:cycles)"
    if ($script:paused) {
        $pauseBtn.Content = '▶'
        $pauseBtn.ToolTip = 'ادامه (Space)'
        $wDot.Fill        = $DOT_IDLE
        $wClock.Opacity   = 0.5
        $wPhase.Text      = "متوقف · $cycleText"
        $wHint.Text       = 'برای ادامه، ▶ را بزن یا کلید Space'
    } else {
        $pauseBtn.Content = '⏸'
        $pauseBtn.ToolTip = 'توقف موقت (Space)'
        $wDot.Fill        = $ACCENT_WORK
        $wClock.Opacity   = 1.0
        $wPhase.Text      = "زمان کار · $cycleText"
        $wHint.Text       = 'کارت را بکش تا جابه‌جا شود · ⏸ توقف · ⚙ تنظیمات'
    }
}

function Toggle-Pause {
    if ($script:view -ne 'work') { return }   # در زمان استراحت توقف معنی ندارد

    if ($script:paused) {
        $script:endAt  = (Get-Date).Add($script:pausedLeft)
        $script:paused = $false
        Set-PauseVisual
        Update-Display ($script:endAt - (Get-Date))
        if ($script:timer) { $script:timer.Start() }
    } else {
        $left = $script:endAt - (Get-Date)
        if ($left.TotalSeconds -lt 0) { $left = [TimeSpan]::Zero }
        $script:pausedLeft = $left
        $script:paused     = $true
        if ($script:timer) { $script:timer.Stop() }
        Set-PauseVisual
        Update-Display $left
    }
}

# ------------------------------------------------------------- نمای تنظیمات
function Show-Setup {
    $script:view   = 'setup'
    $script:locked = $false
    $script:paused = $false
    [FocusLockNative]::Blocking = $false
    [FocusLockNative]::SetTaskbar($true)
    if ($script:timer) { $script:timer.Stop() }

    $widget.Visibility = 'Collapsed'
    $lockUi.Visibility = 'Collapsed'
    $setup.Visibility  = 'Visible'
    $setupError.Visibility = 'Collapsed'

    $workBox.Text   = [string]$script:workMin
    $breakBox.Text  = [string]$script:breakMin
    $longBox.Text   = [string]$script:longMin
    $cyclesBox.Text = [string]$script:cycles

    $w = 460.0
    $h = 580.0
    $area = [System.Windows.SystemParameters]::WorkArea
    $win.Width  = $w
    $win.Height = $h
    $win.Left   = $area.Left + (($area.Width - $w) / 2)
    $win.Top    = $area.Top + (($area.Height - $h) / 2)
    $win.Topmost = $false
    $win.Activate() | Out-Null
    $workBox.Focus() | Out-Null
    $workBox.SelectAll()
}

function Read-Field {
    param($box, [int]$min, [int]$max, [string]$label)
    $value = 0
    $text = ($box.Text -replace '[^\d]', '')
    if (-not [int]::TryParse($text, [ref]$value)) {
        throw "مقدار «$label» را به عدد بنویس."
    }
    if ($value -lt $min -or $value -gt $max) {
        throw "مقدار «$label» باید بین $min تا $max باشد."
    }
    return $value
}

function Start-Session {
    try {
        $w = Read-Field $workBox   1 240 'زمان کار'
        $b = Read-Field $breakBox  1 120 'استراحت کوتاه'
        $l = Read-Field $longBox   1 180 'استراحت بلند'
        $c = Read-Field $cyclesBox 1 24  'تعداد دوره‌ها'
    } catch {
        $setupError.Text = $_.Exception.Message
        $setupError.Visibility = 'Visible'
        return
    }

    $script:workMin  = $w
    $script:breakMin = $b
    $script:longMin  = $l
    $script:cycles   = $c
    Save-Settings

    Build-Dots $wDots 8
    Build-Dots $lDots 12

    $script:cycle = 1
    $script:phase = 'work'
    $script:total = $script:workMin * 60
    $script:endAt = (Get-Date).AddSeconds($script:total)

    $setup.Visibility = 'Collapsed'
    $script:paused = $false
    Enter-WorkMode
    Update-Display ($script:endAt - (Get-Date))
    $script:timer.Start()
}

# ---------------------------------------------------------------- نمای کار
function Enter-WorkMode {
    $script:view   = 'work'
    $script:locked = $false
    [FocusLockNative]::Blocking = $false
    [FocusLockNative]::SetTaskbar($true)

    $setup.Visibility  = 'Collapsed'
    $lockUi.Visibility = 'Collapsed'
    $widget.Visibility = 'Visible'

    $w = 272.0
    $h = 196.0
    $area = [System.Windows.SystemParameters]::WorkArea
    $win.Width  = $w
    $win.Height = $h
    $win.Left   = $area.Right - $w - 20
    $win.Top    = $area.Top + 20

    $wDot.Fill = $ACCENT_WORK
    $wBar.Background = $ACCENT_WORK
    Set-PauseVisual

    $win.Topmost = $true
    Update-Dots
}

# ------------------------------------------------------------ نمای استراحت
function Enter-RestMode {
    $script:view   = 'rest'
    $script:locked = $true
    $script:paused = $false
    [FocusLockNative]::Blocking = $true
    [FocusLockNative]::SetTaskbar($false)

    $setup.Visibility  = 'Collapsed'
    $widget.Visibility = 'Collapsed'
    $lockUi.Visibility = 'Visible'

    $win.Left   = [System.Windows.SystemParameters]::VirtualScreenLeft
    $win.Top    = [System.Windows.SystemParameters]::VirtualScreenTop
    $win.Width  = [System.Windows.SystemParameters]::VirtualScreenWidth
    $win.Height = [System.Windows.SystemParameters]::VirtualScreenHeight

    $lPhase.Text = "$(Phase-Label $script:phase) · پس از دورهٔ $(To-Persian $script:cycle) از $(To-Persian $script:cycles)"
    if ($SkipWord) {
        $lHint.Text = "برای رد کردن استراحت، $SkipWord را تایپ کن · برای بستن برنامه، $Unlock"
    } else {
        $lHint.Text = "برای بستن برنامه، $Unlock را تایپ کن"
    }

    $win.Topmost = $true
    $win.Activate() | Out-Null
    $win.Focus()    | Out-Null
    Update-Dots
}

function Update-Display {
    param([TimeSpan]$remaining)
    if ($remaining.TotalSeconds -lt 0) { $remaining = [TimeSpan]::Zero }

    $mins = [int][Math]::Floor($remaining.TotalMinutes)
    $text = '{0:00}:{1:00}' -f $mins, $remaining.Seconds

    $frac = 0.0
    if ($script:total -gt 0) {
        $elapsed = $script:total - $remaining.TotalSeconds
        $frac = [Math]::Min(1.0, [Math]::Max(0.0, $elapsed / $script:total))
    }

    if ($script:view -eq 'rest') {
        $lClock.Text = $text
        if ($lTrack.ActualWidth -gt 0) { $lBar.Width = $lTrack.ActualWidth * $frac }
    } elseif ($script:view -eq 'work') {
        $wClock.Text = $text
        if ($wTrack.ActualWidth -gt 0) { $wBar.Width = $wTrack.ActualWidth * $frac }
    }
}

function Quit-App {
    $script:allowClose = $true
    $script:locked = $false
    [FocusLockNative]::Blocking = $false
    [FocusLockNative]::SetTaskbar($true)
    [FocusLockNative]::RemoveHook()
    if ($script:timer) { $script:timer.Stop() }
    $win.Close()
}

function Next-Phase {
    Play-Chime
    if ($script:phase -eq 'work') {
        if ($script:cycle -ge $script:cycles) {
            Quit-App   # همهٔ دوره‌ها تمام شد
            return
        }
        if ($script:cycle % 4 -eq 0) { $script:phase = 'longrest' } else { $script:phase = 'rest' }
        $script:total = (Phase-Minutes $script:phase) * 60
        $script:endAt = (Get-Date).AddSeconds($script:total)
        Enter-RestMode
    }
    else {
        $script:cycle = $script:cycle + 1
        $script:phase = 'work'
        $script:total = $script:workMin * 60
        $script:endAt = (Get-Date).AddSeconds($script:total)
        Enter-WorkMode
    }
    Update-Display ($script:endAt - (Get-Date))
}

# ====================================================================== events
$startBtn.Add_Click({ Start-Session })
$closeBtn.Add_Click({ Quit-App })
$gearBtn.Add_Click({ Show-Setup })
$pauseBtn.Add_Click({ Toggle-Pause })

# پیش‌تنظیم‌ها: کار/استراحت/استراحت ب��ند/دوره
$presets = @(
    @{ label = '۲۵ / ۵';  work = 25; break = 5;  long = 15; cycles = 4 },
    @{ label = '۳۰ / ۵';  work = 30; break = 5;  long = 20; cycles = 4 },
    @{ label = '۴۵ / ۱۰'; work = 45; break = 10; long = 25; cycles = 3 },
    @{ label = '۵۰ / ۱۰'; work = 50; break = 10; long = 30; cycles = 2 }
)
foreach ($preset in $presets) {
    $chip = New-Object System.Windows.Controls.Button
    $chip.Content = $preset.label
    $chip.Style = $win.FindResource('ChipButton')
    $chip.Tag = $preset
    $chip.Add_Click({
        $p = $this.Tag
        $workBox.Text   = [string]$p.work
        $breakBox.Text  = [string]$p.break
        $longBox.Text   = [string]$p.long
        $cyclesBox.Text = [string]$p.cycles
        $setupError.Visibility = 'Collapsed'
    })
    $presetsBox.Children.Add($chip) | Out-Null
}

$win.Add_Deactivated({
    if ($script:locked -and -not $script:allowClose) {
        $win.Topmost = $true
        $win.Activate() | Out-Null
    }
})

$win.Add_Closing({
    param($sender, $e)
    if (-not $script:allowClose) { $e.Cancel = $true }
})

# در حالت تنظیمات و کارت کوچک، پنجره با ماوس جابه‌جا می‌شود
$win.Add_MouseLeftButtonDown({
    if (-not $script:locked) {
        try { $win.DragMove() } catch { }
    }
})

$win.Add_PreviewKeyDown({
    param($sender, $e)

    if ($script:view -eq 'setup') {
        if ($e.Key -eq 'Return') { Start-Session; $e.Handled = $true }
        return   # در صفحهٔ تنظیمات، تایپ کردن آزاد است
    }

    $key = $e.Key.ToString()

    # در زمان کار، کلید Space = توقف / ادامه
    if ($script:view -eq 'work' -and $key -eq 'Space') {
        Toggle-Pause
        $e.Handled = $true
        return
    }

    if ($key.Length -eq 1) {
        $script:typed = ($script:typed + $key).ToLower()
        if ($script:typed.Length -gt 40) {
            $script:typed = $script:typed.Substring($script:typed.Length - 40)
        }
        if ($script:typed.EndsWith($Unlock.ToLower())) {
            $script:typed = ''
            Quit-App
            return
        }
        if ($script:locked -and $SkipWord -and $script:typed.EndsWith($SkipWord.ToLower())) {
            $script:typed = ''
            Next-Phase
            return
        }
    }
    $e.Handled = $true
})

$script:timer = New-Object System.Windows.Threading.DispatcherTimer
$script:timer.Interval = [TimeSpan]::FromMilliseconds(250)
$script:timer.Add_Tick({
    if ($script:view -eq 'setup' -or $script:paused) { return }
    $remaining = $script:endAt - (Get-Date)
    if ($remaining.TotalSeconds -le 0) {
        Next-Phase
    } else {
        Update-Display $remaining
    }
})

# ========================================================================= run
try {
    try { [FocusLockNative]::InstallHook() | Out-Null } catch { }

    Load-Settings
    Show-Setup
    if ($Start) { Start-Session }

    $win.ShowDialog() | Out-Null
}
finally {
    [FocusLockNative]::Blocking = $false
    [FocusLockNative]::SetTaskbar($true)
    [FocusLockNative]::RemoveHook()
}
