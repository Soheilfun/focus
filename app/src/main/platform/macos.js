'use strict'

const { app, globalShortcut } = require('electron')

/**
 * macOS lock layer (works, with weaker guarantees than Windows).
 *
 * Kiosk mode plus hiding the Dock covers the screen and removes Mission
 * Control gestures from view. Fully swallowing Command+Tab needs Accessibility
 * permission and a native event tap; that is the planned next step here and it
 * is the only file that has to change for it.
 */

const BLOCKED_ACCELERATORS = ['Command+Tab', 'Command+H', 'Command+M', 'Command+Q', 'Control+Up']

const capabilities = {
	label: 'macOS',
	blocksLauncherKey: false,
	blocksAppSwitching: false,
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
	try {
		if (app.dock) app.dock.hide()
	} catch {
		// ignore
	}
	for (const win of windows) {
		if (!win || win.isDestroyed()) continue
		try {
			win.setKiosk(true)
			win.setAlwaysOnTop(true, 'screen-saver')
			win.setVisibleOnAllWorkspaces(true, { visibleOnFullScreen: true })
		} catch {
			// ignore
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
	try {
		if (app.dock) app.dock.show()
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

module.exports = { name: 'macos', capabilities, enterLock, exitLock }
