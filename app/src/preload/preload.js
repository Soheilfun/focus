'use strict'

const { contextBridge, ipcRenderer } = require('electron')

/** The only bridge between the UI and the main process. */
contextBridge.exposeInMainWorld('focusLock', {
	platform: process.platform,
	getSettings: () => ipcRenderer.invoke('settings:get'),
	getPresets: () => ipcRenderer.invoke('settings:presets'),
	getLimits: () => ipcRenderer.invoke('settings:limits'),
	validate: (values) => ipcRenderer.invoke('settings:validate', values),
	saveSettings: (patch) => ipcRenderer.invoke('settings:save', patch),
	startSession: (patch) => ipcRenderer.invoke('session:start', patch),
	getState: () => ipcRenderer.invoke('session:state'),
	togglePause: () => ipcRenderer.send('session:toggle-pause'),
	openSetup: () => ipcRenderer.send('session:open-setup'),
	quit: () => ipcRenderer.send('session:quit'),
	sendWord: (word) => ipcRenderer.send('lock:word', word),
	onState: (callback) => {
		const listener = (_event, state) => callback(state)
		ipcRenderer.on('session:state', listener)
		return () => ipcRenderer.removeListener('session:state', listener)
	},
})
