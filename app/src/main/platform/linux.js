'use strict'

const { globalShortcut } = require('electron')

/**
 * Linux lock layer (best effort).
 *
 * Behaviour depends on the desktop environment: on X11 a fullscreen always on
 * top window plus shortcut grabs work well, while Wayland compositors refuse
 * global grabs. A per-compositor idle/lock integration can be added here later.
 */

const BLOCKED_ACCELERATORS = ['Super', 'Alt+Tab', 'Alt+F4', 'Control+Alt+T']

const capabilities = {
	label: 'Linux',
	blocksLauncherKey: false,
	blocksAppSwitching: false,
	hidesTaskbar: false,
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
			win.setFullScreen(true)
			win.setAlwaysOnTop(true, 'screen-saver')
			win.setSkipTaskbar(true)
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
	for (const win of windows) {
		if (!win || win.isDestroyed()) continue
		try {
			win.setFullScreen(false)
			win.setAlwaysOnTop(false)
		} catch {
			// ignore
		}
	}
}

module.exports = { name: 'linux', capabilities, enterLock, exitLock }
