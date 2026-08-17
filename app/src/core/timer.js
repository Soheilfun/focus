'use strict'

/**
 * Pure focus-session state machine.
 *
 * This file must stay free of Electron and OS specific code so it can be
 * reused by any future front-end (Windows, macOS, Linux, mobile, web).
 */

const PHASES = Object.freeze({
	IDLE: 'idle',
	WORK: 'work',
	SHORT_BREAK: 'shortBreak',
	LONG_BREAK: 'longBreak',
	DONE: 'done',
})

const MINUTE_MS = 60 * 1000

function isBreakPhase(phase) {
	return phase === PHASES.SHORT_BREAK || phase === PHASES.LONG_BREAK
}

class FocusSession {
	constructor(settings, options = {}) {
		this.now = options.now || (() => Date.now())
		this.settings = Object.assign(
			{ work: 30, shortBreak: 5, longBreak: 20, cycles: 4, longBreakEvery: 4 },
			settings || {},
		)
		this.phase = PHASES.IDLE
		this.cycle = 0
		this.paused = false
		this._endsAt = 0
		this._frozenRemaining = 0
		this._listeners = new Map()
	}

	/** Subscribe to 'phase', 'tick' or 'finish'. */
	on(event, handler) {
		if (!this._listeners.has(event)) this._listeners.set(event, [])
		this._listeners.get(event).push(handler)
		return this
	}

	_emit(event) {
		const handlers = this._listeners.get(event)
		if (!handlers) return
		const snapshot = this.state()
		for (const handler of handlers) handler(snapshot)
	}

	_durationFor(phase) {
		if (phase === PHASES.WORK) return this.settings.work * MINUTE_MS
		if (phase === PHASES.SHORT_BREAK) return this.settings.shortBreak * MINUTE_MS
		if (phase === PHASES.LONG_BREAK) return this.settings.longBreak * MINUTE_MS
		return 0
	}

	start() {
		this.cycle = 1
		this._enter(PHASES.WORK)
		return this.state()
	}

	_enter(phase) {
		const duration = this._durationFor(phase)
		this.phase = phase
		this.paused = false
		this._frozenRemaining = duration
		this._endsAt = this.now() + duration
		this._emit('phase')
	}

	remainingMs() {
		if (this.phase === PHASES.IDLE || this.phase === PHASES.DONE) return 0
		if (this.paused) return this._frozenRemaining
		return Math.max(0, this._endsAt - this.now())
	}

	totalMs() {
		return this._durationFor(this.phase)
	}

	progress() {
		const total = this.totalMs()
		if (!total) return 0
		return Math.min(1, Math.max(0, 1 - this.remainingMs() / total))
	}

	isLocked() {
		return isBreakPhase(this.phase)
	}

	/** Pausing is only allowed while working; breaks are meant to be unskippable time away. */
	canPause() {
		return this.phase === PHASES.WORK
	}

	pause() {
		if (!this.canPause() || this.paused) return false
		this._frozenRemaining = this.remainingMs()
		this.paused = true
		this._emit('phase')
		return true
	}

	resume() {
		if (!this.paused) return false
		this.paused = false
		this._endsAt = this.now() + this._frozenRemaining
		this._emit('phase')
		return true
	}

	togglePause() {
		return this.paused ? this.resume() : this.pause()
	}

	/** Ends the current phase right now and moves on. */
	skip() {
		if (this.phase === PHASES.IDLE || this.phase === PHASES.DONE) return false
		this._advance()
		return true
	}

	/** Call on a short interval (for example every 250 ms). */
	tick() {
		if (this.phase === PHASES.IDLE || this.phase === PHASES.DONE || this.paused) {
			return this.state()
		}
		if (this.remainingMs() <= 0) this._advance()
		else this._emit('tick')
		return this.state()
	}

	_advance() {
		if (this.phase === PHASES.WORK) {
			if (this.cycle >= this.settings.cycles) {
				this._finish()
				return
			}
			const every = this.settings.longBreakEvery
			const useLongBreak = every > 0 && this.cycle % every === 0
			this._enter(useLongBreak ? PHASES.LONG_BREAK : PHASES.SHORT_BREAK)
			return
		}
		if (isBreakPhase(this.phase)) {
			this.cycle += 1
			this._enter(PHASES.WORK)
		}
	}

	_finish() {
		this.phase = PHASES.DONE
		this.paused = false
		this._frozenRemaining = 0
		this._endsAt = this.now()
		this._emit('phase')
		this._emit('finish')
	}

	state() {
		return {
			phase: this.phase,
			cycle: this.cycle,
			cycles: this.settings.cycles,
			paused: this.paused,
			locked: this.isLocked(),
			canPause: this.canPause(),
			remainingMs: this.remainingMs(),
			totalMs: this.totalMs(),
			progress: this.progress(),
			settings: Object.assign({}, this.settings),
		}
	}
}

function formatClock(ms) {
	const totalSeconds = Math.max(0, Math.ceil(ms / 1000))
	const minutes = Math.floor(totalSeconds / 60)
	const seconds = totalSeconds % 60
	return String(minutes).padStart(2, '0') + ':' + String(seconds).padStart(2, '0')
}

module.exports = { FocusSession, PHASES, MINUTE_MS, isBreakPhase, formatClock }
