'use strict'

const path = require('node:path')
const { app, BrowserWindow, globalShortcut, ipcMain, screen } = require('electron')

const { FocusSession, PHASES } = require('../core/timer')
const settingsStore = require('../core/settings')
const platform = require('./platform')

const TICK_MS = 250
const PAUSE_HOTKEY = 'Alt+Shift+P'
const RENDERER_DIR = path.join(__dirname, '..', 'renderer')
const PRELOAD_PATH = path.join(__dirname, '..', 'preload', 'preload.js')
const WINDOW_ICON = path.join(__dirname, '..', 'assets', 'icon.png')

let settings = settingsStore.sanitize(settingsStore.DEFAULTS)
let settingsPath = null
let session = null
let ticker = null
let setupWindow = null
let widgetWindow = null
let lockWindows = []
let quitting = false

function rendererFile(name) {
	return path.join(RENDERER_DIR, name)
}

function webPreferences() {
	return {
		preload: PRELOAD_PATH,
		contextIsolation: true,
		nodeIntegration: false,
		sandbox: false,
		backgroundThrottling: false,
	}
}

/* ------------------------------------------------------------------ state */

function currentState() {
	const base = session
		? session.state()
		: {
				phase: PHASES.IDLE,
				cycle: 0,
				cycles: settings.cycles,
				paused: false,
				locked: false,
				canPause: false,
				remainingMs: 0,
				totalMs: 0,
				progress: 0,
				settings: Object.assign({}, settings),
			}
	return Object.assign({}, base, {
		platform: platform.platform,
		capabilities: platform.capabilities,
		words: { unlock: settings.unlockWord, skip: settings.skipWord },
	})
}

function broadcastState() {
	const state = currentState()
	const targets = [widgetWindow].concat(lockWindows)
	for (const win of targets) {
		if (win && !win.isDestroyed()) win.webContents.send('session:state', state)
	}
}

/* ---------------------------------------------------------------- windows */

function showSetupWindow(query) {
	if (setupWindow && !setupWindow.isDestroyed()) {
		if (query) setupWindow.loadFile(rendererFile('setup.html'), { query })
		setupWindow.show()
		setupWindow.focus()
		return setupWindow
	}
	setupWindow = new BrowserWindow({
		width: 470,
		height: 660,
		resizable: false,
		maximizable: false,
		fullscreenable: false,
		title: 'Focus Lock',
		icon: WINDOW_ICON,
		backgroundColor: '#14181C',
		autoHideMenuBar: true,
		show: false,
		webPreferences: webPreferences(),
	})
	setupWindow.setMenuBarVisibility(false)
	setupWindow.loadFile(rendererFile('setup.html'), query ? { query } : undefined)
	setupWindow.once('ready-to-show', () => {
		if (setupWindow && !setupWindow.isDestroyed()) setupWindow.show()
	})
	setupWindow.on('closed', () => {
		setupWindow = null
		if (!session && !quitting) app.quit()
	})
	return setupWindow
}

function closeSetupWindow() {
	if (setupWindow && !setupWindow.isDestroyed()) {
		const win = setupWindow
		setupWindow = null
		win.destroy()
	}
}

function createWidgetWindow() {
	if (widgetWindow && !widgetWindow.isDestroyed()) {
		widgetWindow.showInactive()
		return widgetWindow
	}
	const workArea = screen.getPrimaryDisplay().workArea
	const width = 300
	const height = 210
	widgetWindow = new BrowserWindow({
		width,
		height,
		x: workArea.x + workArea.width - width - 24,
		y: workArea.y + 24,
		frame: false,
		transparent: true,
		backgroundColor: '#00000000',
		resizable: false,
		movable: true,
		minimizable: false,
		maximizable: false,
		fullscreenable: false,
		skipTaskbar: true,
		hasShadow: false,
		alwaysOnTop: true,
		title: 'Focus Lock',
		icon: WINDOW_ICON,
		webPreferences: webPreferences(),
	})
	widgetWindow.setAlwaysOnTop(true, 'floating')
	widgetWindow.loadFile(rendererFile('widget.html'))
	widgetWindow.on('close', (event) => {
		if (!quitting) event.preventDefault()
	})
	return widgetWindow
}

function destroyWidgetWindow() {
	if (widgetWindow && !widgetWindow.isDestroyed()) {
		const win = widgetWindow
		widgetWindow = null
		win.destroy()
	} else {
		widgetWindow = null
	}
}

function openLockWindows() {
	if (lockWindows.length) return
	if (widgetWindow && !widgetWindow.isDestroyed()) widgetWindow.hide()
	for (const display of screen.getAllDisplays()) {
		const bounds = display.bounds
		const win = new BrowserWindow({
			x: bounds.x,
			y: bounds.y,
			width: bounds.width,
			height: bounds.height,
			frame: false,
			fullscreen: true,
			resizable: false,
			movable: false,
			minimizable: false,
			maximizable: false,
			closable: false,
			skipTaskbar: true,
			alwaysOnTop: true,
			backgroundColor: '#0C1712',
			title: 'Focus Lock',
			icon: WINDOW_ICON,
			webPreferences: webPreferences(),
		})
		win.loadFile(rendererFile('lock.html'))
		win.on('close', (event) => {
			if (!quitting) event.preventDefault()
		})
		win.on('blur', () => {
			setTimeout(() => {
				if (quitting || win.isDestroyed()) return
				if (session && session.isLocked()) win.focus()
			}, 80)
		})
		lockWindows.push(win)
	}
	platform.enterLock(lockWindows)
	if (lockWindows[0]) lockWindows[0].focus()
}

function closeLockWindows() {
	if (!lockWindows.length) return
	const windows = lockWindows
	lockWindows = []
	platform.exitLock(windows)
	for (const win of windows) {
		if (!win.isDestroyed()) win.destroy()
	}
	registerHotkeys()
}

/* --------------------------------------------------------------- session */

function startTicker() {
	stopTicker()
	ticker = setInterval(() => {
		if (!session) return
		session.tick()
	}, TICK_MS)
}

function stopTicker() {
	if (ticker) {
		clearInterval(ticker)
		ticker = null
	}
}

function handlePhaseChange(state) {
	if (state.phase === PHASES.DONE) {
		finishSession()
		return
	}
	if (state.locked) {
		openLockWindows()
	} else {
		closeLockWindows()
		const widget = createWidgetWindow()
		if (widget && !widget.isVisible()) widget.showInactive()
	}
	broadcastState()
}

function startSession(patch) {
	settings = settingsStore.save(settingsPath, Object.assign({}, settings, patch || {}))
	stopTicker()
	session = new FocusSession(settings)
	session.on('phase', handlePhaseChange)
	session.on('tick', broadcastState)
	closeSetupWindow()
	session.start()
	startTicker()
	return currentState()
}

function finishSession() {
	stopTicker()
	closeLockWindows()
	destroyWidgetWindow()
	session = null
	showSetupWindow({ done: '1' })
}

function togglePause() {
	if (!session || !session.canPause()) return
	session.togglePause()
	broadcastState()
}

function openSetupFromWidget() {
	if (session && session.canPause() && !session.paused) {
		session.pause()
		broadcastState()
	}
	showSetupWindow()
}

function handleTypedWord(rawWord) {
	const word = String(rawWord || '').trim().toLowerCase()
	if (!word) return
	if (word === String(settings.unlockWord).toLowerCase()) {
		quitApp()
		return
	}
	const skipWord = String(settings.skipWord || '').toLowerCase()
	if (skipWord && word === skipWord && session && session.isLocked()) {
		session.skip()
	}
}

function quitApp() {
	quitting = true
	stopTicker()
	session = null
	try {
		platform.exitLock(lockWindows)
	} catch {
		// ignore
	}
	lockWindows = []
	try {
		globalShortcut.unregisterAll()
	} catch {
		// ignore
	}
	for (const win of BrowserWindow.getAllWindows()) {
		if (!win.isDestroyed()) win.destroy()
	}
	app.quit()
}

function registerHotkeys() {
	try {
		if (!globalShortcut.isRegistered(PAUSE_HOTKEY)) {
			globalShortcut.register(PAUSE_HOTKEY, () => togglePause())
		}
	} catch {
		// A busy hotkey is not fatal: the widget button still works.
	}
}

/* ------------------------------------------------------------------- ipc */

function registerIpc() {
	ipcMain.handle('settings:get', () => settingsStore.sanitize(settings))
	ipcMain.handle('settings:presets', () => settingsStore.PRESETS)
	ipcMain.handle('settings:limits', () => settingsStore.LIMITS)
	ipcMain.handle('settings:validate', (_event, values) => settingsStore.validate(values))
	ipcMain.handle('settings:save', (_event, patch) => {
		settings = settingsStore.save(settingsPath, Object.assign({}, settings, patch || {}))
		return settings
	})
	ipcMain.handle('session:start', (_event, patch) => startSession(patch))
	ipcMain.handle('session:state', () => currentState())
	ipcMain.on('session:toggle-pause', () => togglePause())
	ipcMain.on('session:open-setup', () => openSetupFromWidget())
	ipcMain.on('session:quit', () => quitApp())
	ipcMain.on('lock:word', (_event, word) => handleTypedWord(word))
}

/* ------------------------------------------------------------- bootstrap */

if (!app.requestSingleInstanceLock()) {
	app.quit()
} else {
	app.on('second-instance', () => {
		if (setupWindow && !setupWindow.isDestroyed()) {
			setupWindow.show()
			setupWindow.focus()
		} else if (!session) {
			showSetupWindow()
		}
	})

	app.whenReady().then(() => {
		settingsPath = path.join(app.getPath('userData'), 'settings.json')
		settings = settingsStore.load(settingsPath)
		registerIpc()
		registerHotkeys()
		showSetupWindow()

		app.on('activate', () => {
			if (!session) showSetupWindow()
		})
	})

	app.on('window-all-closed', () => {
		if (!session) app.quit()
	})

	app.on('before-quit', () => {
		quitting = true
		stopTicker()
		try {
			globalShortcut.unregisterAll()
		} catch {
			// ignore
		}
	})
}
