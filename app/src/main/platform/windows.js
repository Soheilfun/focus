'use strict'

const { globalShortcut } = require('electron')

/**
 * Windows lock layer.
 *
 * Escape routes are swallowed by registering them as global shortcuts that do
 * nothing. Ctrl+Alt+Del is reserved by Windows itself and can never be taken
 * over by a normal application, which is why the app makes distraction hard
 * rather than impossible.
 */

const BLOCKED_ACCELERATORS = [
	'Super',
	'Super+D',
	'Super+E',
	'Super+R',
	'Super+L',
	'Alt+Tab',
	'Alt+Escape',
	'Alt+F4',
	'Control+Escape',
	'Control+Shift+Escape',
	'F11',
]

const capabilities = {
	label: 'Windows',
	blocksLauncherKey: true,
	blocksAppSwitching: true,
	hidesTaskbar: true,
	blocksCtrlAltDel: false,
}

function enterLock(windows) {
	const blocked = []
	const failed = []
	for (const accelerator of BLOCKED_ACCELERATORS) {
		try {
			if (globalShortcut.register(accelerator, () => {})) blocked.push(accelerator)
			else failed.push(accelerator)
		} catch {
			failed.push(accelerator)
		}
	}
	for (const win of windows) {
		if (!win || win.isDestroyed()) continue
		try {
			win.setSkipTaskbar(true)
			win.setKiosk(true)
			win.setAlwaysOnTop(true, 'screen-saver')
			win.setVisibleOnAllWorkspaces(true, { visibleOnFullScreen: true })
		} catch {
			// A single window failing must not break the whole break screen.
		}
	}
	return { blocked, failed }
}

function exitLock(windows) {
	try {
		globalShortcut.unregisterAll()
	} catch {
		// ignore
	}
	for (const win of windows) {
		if (!win || win.isDestroyed()) continue
		try {
			win.setKiosk(false)
			win.setAlwaysOnTop(false)
		} catch {
			// ignore
		}
	}
}

module.exports = { name: 'windows', capabilities, enterLock, exitLock }
