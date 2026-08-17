# Focus Lock 3.0.0

A tiny focus timer for Windows. While you work, the computer is completely free.
When a break starts, the screen is covered and the keyboard shortcuts that would
let you escape are blocked, so the break actually happens.

**No Electron. No Node.js. No npm. No downloads.** The whole app is plain C#
(WinForms) compiled by the C# compiler that is already inside Windows, so the
build takes about two seconds and works offline. The result is a single small
`FocusLock.exe` (~100 KB).

## Build (2 seconds, offline)

1. Unzip this folder anywhere, e.g. `C:\FocusLock`.
2. Double-click **`Build.bat`**.
3. `FocusLock.exe` appears next to it. Double-click to run.

Requirement: .NET Framework 4.x, which is part of Windows 10 and 11. If
`Build.bat` cannot find the compiler, enable ".NET Framework 4.x Advanced
Services" in "Turn Windows features on or off".

## Install like a normal app (optional)

Double-click **`Install.bat`**. It copies the app to
`%LOCALAPPDATA%\Programs\FocusLock`, adds a Start-menu entry and a desktop
shortcut, and registers Focus Lock in Settings → Apps so it can be uninstalled
like any other program. No admin rights required.

To remove it: Settings → Apps → Focus Lock → Uninstall, or run `Uninstall.bat`.

## How it works

1. The welcome window opens first. Pick a preset (25/5, 30/5, 45/10, 50/10) or
   type your own work minutes, short break, long break, number of cycles, and
   how often the long break should appear.
2. During work a small card sits in the top-right corner: phase name, countdown,
   progress bar, and one dot per cycle. Drag it anywhere. The rest of the
   computer is untouched.
3. When the break starts, every monitor is covered by a full-screen green page
   with the countdown. `Win`, `Alt+Tab`, `Alt+F4`, `Ctrl+Esc` and the taskbar
   are disabled while it is up.
4. Work resumes automatically, cycle after cycle, until everything is done.

## Controls

| Action | How |
| --- | --- |
| Pause / resume work | `Alt+Shift+P`, `Space`, or the ⏸ button on the card |
| Change the times | The ⚙ button on the card |
| Skip the current break | Type `skip` on the lock screen |
| Quit completely | Type `unlock` on the lock screen or the card |

Breaks cannot be paused on purpose — that is the point of the app.

## Settings file

Your numbers and unlock words are stored in
`%APPDATA%\FocusLock\settings.ini`:

```ini
work=30
shortBreak=5
longBreak=20
cycles=4
longBreakEvery=4
unlockWord=unlock
skipWord=skip
```

Edit the two words there if you want a different escape phrase.

## Source layout

```
src/Settings.cs     saved times, defaults, ini read/write
src/Session.cs      phases, drift-proof countdown, cycle logic
src/Native.cs       key blocking + taskbar hide/show (Win32)
src/Ui.cs           colors, Persian digits, drawing helpers
src/SetupForm.cs    welcome / settings window
src/WidgetForm.cs   the small work card
src/LockForm.cs     the full-screen break page
src/App.cs          controller, timer, entry point
```

The UI is in Persian; the code and build scripts are plain ASCII.

## Portability

The timer logic (`Settings.cs`, `Session.cs`) has no Windows-specific code, so a
macOS or Linux front-end can be added later without touching it. Only
`Native.cs`, `LockForm.cs`, `WidgetForm.cs`, and `SetupForm.cs` are
Windows-specific.

## License

MIT — see `LICENSE`.
