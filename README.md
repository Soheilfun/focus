<div align="center">

<img src="assets/icon-256.png" width="128" alt="Focus Lock">

# Focus Lock

**The focus timer that makes the break actually happen.**

While you work, your computer is completely free.<br>
When the break starts, the screen locks &mdash; and stays locked.

![Windows](https://img.shields.io/badge/Windows%2010%20%7C%2011-0078D6?style=for-the-badge&logo=windows&logoColor=white)
![C#](https://img.shields.io/badge/C%23%20WinForms-5E9FE8?style=for-the-badge&logo=csharp&logoColor=white)
![No Electron](https://img.shields.io/badge/no%20Electron-72BC8F?style=for-the-badge)
![100 KB](https://img.shields.io/badge/~100%20KB-2783DE?style=for-the-badge)
![MIT](https://img.shields.io/badge/MIT-9BA6B2?style=for-the-badge)

[Quick start](#-quick-start) &nbsp;&middot;&nbsp; [Controls](#-controls) &nbsp;&middot;&nbsp; [Settings](#-settings) &nbsp;&middot;&nbsp; [Troubleshooting](#-troubleshooting) &nbsp;&middot;&nbsp; [فارسی](README.fa.md)

</div>

---

## ✨ Why this one is different

Most timers politely *suggest* a break. This one enforces it.

| | |
| --- | --- |
| 💻 **While you work** | Nothing is blocked. No nagging. Just a small card in the corner that you can drag anywhere. |
| 🔒 **While you rest** | Every monitor is covered full-screen. `Win`, `Alt+Tab`, `Alt+F4`, `Ctrl+Esc` and the taskbar stop working &mdash; but pause, skip and exit buttons stay right there on screen. |
| 🪶 **Footprint** | A single `FocusLock.exe`, about **100 KB**. No services, no auto-updater, no telemetry. |
| 🚫 **Dependencies** | **No Electron. No Node.js. No npm. No internet.** Only what Windows already ships with. |
| ⚡ **Build time** | About **2 seconds**, fully offline, using the C# compiler already inside Windows. |

---

## 🚀 Quick start

```text
1. Extract the ZIP   ──►  C:\FocusLock
2. Double-click      ──►  Build.bat        (~2 seconds)
3. Double-click      ──►  FocusLock.exe
```

> ⚠️ **Extract first.** If you run `Build.bat` from inside the ZIP preview window, Windows unpacks it into a temporary folder and the new `.exe` is thrown away with it.

**Requirement:** .NET Framework 4.x &mdash; already part of Windows 10 and 11.

---

## 📦 Install it like a normal app (optional)

Double-click **`Install.bat`** and Focus Lock is:

- copied to `%LOCALAPPDATA%\Programs\FocusLock`
- added to the **Start menu** and the **desktop**
- listed in **Settings → Apps**, so it uninstalls like any other program

No admin rights required. To remove it: run `Uninstall.bat`, or Settings → Apps → Focus Lock → Uninstall.

---

## 🖼 What it looks like

**Work — a small card in the top-right corner, drag it anywhere**

```text
+--------------------------------------+
|  [ll]  [gear]               WORK  o  |
|                                      |
|                24:37                 |
|   ##############.................    |
|                * * o o               |
+--------------------------------------+
```

**Break — full screen, on every monitor**

```text
+======================================+
|                                      |
|              SHORT BREAK             |
|                                      |
|                 04:52                |
|                                      |
|       Stand up. Water. Look far.     |
|                                      |
|   [ll Pause] [>> Skip] [X Exit app]  |
+======================================+
```

The on-screen text is in Persian; the layout is exactly the one above.

---

## ⌨️ Controls

| Action | On the work card | On the break screen |
| --- | --- | --- |
| ⏸ Pause / resume | ⏸ button &nbsp;·&nbsp; `Space` &nbsp;·&nbsp; `Alt+Shift+P` | ⏸ button &nbsp;·&nbsp; `Space` &nbsp;·&nbsp; `Alt+Shift+P` |
| ⏹ End the session | ⏹ button → back to the welcome screen | — |
| ⚙ Change the times | ⚙ button | — |
| ⏭ Skip the break | — | ⏭ button &nbsp;·&nbsp; type `skip` |
| ✕ Quit the app | ✕ button &nbsp;·&nbsp; `Esc` &nbsp;·&nbsp; `Alt+Shift+Q` | ✕ button &nbsp;·&nbsp; `Esc` &nbsp;·&nbsp; `Alt+Shift+Q` |

> The timer can now be paused during a break too, and the app can be closed at any moment &mdash; typing `unlock` still works, but you no longer need it.

---

## 🔁 How a session runs

```text
Welcome screen ─► Work 30m ─► Break 5m [LOCKED] ─► Work 30m ─► Break 5m [LOCKED]
               └─► after 4 blocks ─► Long break 20m [LOCKED] ─► Done
```

Pick a preset — **25/5**, **30/5**, **45/10**, **50/10** — or type your own work minutes, short break, long break, number of cycles, and how often the long break should appear.

---

## ⚙️ Settings

Everything lives in one tiny file: `%APPDATA%\FocusLock\settings.ini`

```ini
work=30            ; work minutes
shortBreak=5       ; short break minutes
longBreak=20       ; long break minutes
cycles=4           ; total number of work blocks
longBreakEvery=4   ; long break after every N blocks
unlockWord=unlock  ; type this to quit
skipWord=skip      ; type this to skip a break
```

Change `unlockWord` if `unlock` feels too easy to type.

---

## 🗂 Project structure

```text
FocusLock/
├─ Build.bat        compile → FocusLock.exe (also writes build-log.txt)
├─ Install.bat      install as a normal Windows app
├─ Uninstall.bat    clean removal
├─ assets/          icon
├─ tools/           shortcut helpers (.vbs)
└─ src/
   ├─ Settings.cs   saved times, defaults, ini read/write
   ├─ Session.cs    phases, drift-proof countdown, cycle logic
   ├─ Native.cs     key blocking + taskbar hide/show (Win32)
   ├─ Ui.cs         colors, Persian digits, drawing helpers
   ├─ SetupForm.cs  welcome / settings window
   ├─ WidgetForm.cs the small work card
   ├─ LockForm.cs   the full-screen break page
   └─ App.cs        controller, timer, entry point
```

---

## 🩺 Troubleshooting

<details>
<summary><b>FocusLock.exe was not created</b></summary>

1. **Most common cause:** `Build.bat` was run from inside the ZIP. Extract to a real folder such as `C:\FocusLock` first.
2. Open **`build-log.txt`** next to `Build.bat` — it holds the full compiler output and the exact error.
3. "compiler not found" → enable *.NET Framework 4.x Advanced Services* in **Turn Windows features on or off**.
4. Log looks clean but there is no `.exe`? Your antivirus removed it — the app hooks the keyboard to lock breaks. Add the folder to Defender exclusions and build again.
5. Black window flashes and closes → right-click `Build.bat` → Properties → **Unblock**, or drag it into an open `cmd` window.

</details>

<details>
<summary><b>Emergency exit</b></summary>

The ✕ button, `Esc` and `Alt+Shift+Q` close the app instantly, even while the break screen is up. As a last resort, `Ctrl+Alt+Del` can never be blocked by an application: open Task Manager and end `FocusLock.exe`. Your settings stay intact either way.

</details>

---

## 🌍 Roadmap

- [x] Native Windows build with zero dependencies
- [x] One-click install / uninstall
- [ ] Daily statistics (blocks completed)
- [ ] Start with Windows
- [ ] macOS and Linux front-ends — the timer core (`Settings.cs`, `Session.cs`) is already platform-free

---

## 📄 License

MIT — see [LICENSE](LICENSE).

<div align="center">

Made for deep work. 🎧<br>
<sub><b>Work freely. Rest completely.</b></sub>

</div>
