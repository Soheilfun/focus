# Focus Lock

A focus timer that leaves your computer completely free while you work and locks
the screen during breaks, so breaks are actually breaks. Persian,
right-to-left interface.

## Build the Windows installer

1. Install the Node.js LTS release from nodejs.org (one time only).
2. Double-click `Build-Setup.bat` and wait.
3. Two files appear in `app\dist`:
   - `FocusLock-Setup-2.0.0.exe` — installer with Start menu and desktop shortcuts
   - `FocusLock-2.0.0-portable.exe` — single file, no installation

To just run the app without building anything, double-click `Run.bat`.

## Behaviour

- **Work** — the machine is yours; only a small draggable countdown card stays
  in the corner. Pause with the ⏸ button, `Space`, or `Alt+Shift+P`.
- **Break** — every display is covered by a fullscreen lock, the taskbar is
  hidden and escape shortcuts (Windows key, `Alt+Tab`, `Alt+Esc`, `Ctrl+Esc`,
  `Alt+F4`) are swallowed. Type `skip` to cut the break short, `unlock` to quit.
- **Cycles** — after every N work cycles you get a long break; the session ends
  when the configured number of cycles is done.
- Pausing is deliberately disabled during breaks.

## Layout

```
Build-Setup.bat            build the installer and the portable exe
Run.bat                    run the app
app/                       Electron app (current version, cross-platform ready)
  src/core/                pure session logic + settings, no OS calls
  src/main/platform/       one lock implementation per OS
  src/renderer/            welcome screen, widget, lock screen
  test/                    node:test suite for the core (npm test)
legacy/windows-powershell/ the original Windows-only PowerShell/WPF version
assets/                    shared icons
```

Adding macOS or Linux later means implementing `enterLock`, `exitLock` and
`capabilities` in a new `app/src/main/platform/<os>.js`. Nothing else changes;
`npm run dist:mac` and `npm run dist:linux` are already configured.

## Notes and limits

- `Ctrl+Alt+Del` is reserved by Windows itself and cannot be intercepted by a
  normal application, so this tool makes distraction hard, not impossible.
- Killing the process from Task Manager ends the lock; restart Explorer from
  Task Manager if the taskbar does not come back.
- Settings live in `%APPDATA%\Focus Lock\settings.json`.

See `README.fa.md` for the Persian guide. MIT licensed.
