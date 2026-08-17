'use strict'

/**
 * Platform layer.
 *
 * Everything OS specific about locking the machine lives behind this small
 * interface, so adding macOS or Linux support later means writing one file
 * and nothing else:
 *
 *   enterLock(windows)  -> make the given windows inescapable
 *   exitLock(windows)   -> undo everything enterLock did
 *   capabilities        -> what this OS can actually enforce
 */

function pickImplementation() {
	if (process.platform === 'win32') return require('./windows')
	if (process.platform === 'darwin') return require('./macos')
	return require('./linux')
}

const implementation = pickImplementation()

module.exports = {
	name: implementation.name,
	platform: process.platform,
	capabilities: implementation.capabilities,
	enterLock: implementation.enterLock,
	exitLock: implementation.exitLock,
}
