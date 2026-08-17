'use strict'

const test = require('node:test')
const assert = require('node:assert/strict')

const { FocusSession, PHASES, MINUTE_MS, formatClock } = require('../src/core/timer')
const { sanitize, validate, DEFAULTS } = require('../src/core/settings')

function harness(overrides) {
	let clock = 0
	const settings = Object.assign(
		{ work: 1, shortBreak: 1, longBreak: 2, cycles: 2, longBreakEvery: 2 },
		overrides || {},
	)
	const session = new FocusSession(settings, { now: () => clock })
	return {
		session,
		advance(ms) {
			clock += ms
			session.tick()
		},
	}
}

test('starts in idle and moves to work', () => {
	const { session } = harness()
	assert.equal(session.phase, PHASES.IDLE)
	session.start()
	assert.equal(session.phase, PHASES.WORK)
	assert.equal(session.cycle, 1)
	assert.equal(session.isLocked(), false)
})

test('work rolls into a short break and then the next work cycle', () => {
	const { session, advance } = harness({ cycles: 3 })
	session.start()
	advance(MINUTE_MS)
	assert.equal(session.phase, PHASES.SHORT_BREAK)
	assert.equal(session.isLocked(), true)
	advance(MINUTE_MS)
	assert.equal(session.phase, PHASES.WORK)
	assert.equal(session.cycle, 2)
})

test('long break arrives on the configured interval', () => {
	const { session, advance } = harness({ cycles: 4, longBreakEvery: 2 })
	session.start()
	advance(MINUTE_MS) // short break after cycle 1
	advance(MINUTE_MS) // work cycle 2
	advance(MINUTE_MS)
	assert.equal(session.phase, PHASES.LONG_BREAK)
	assert.equal(session.totalMs(), 2 * MINUTE_MS)
})

test('session finishes after the last work cycle', () => {
	const { session, advance } = harness({ cycles: 2 })
	let finished = 0
	session.on('finish', () => { finished += 1 })
	session.start()
	advance(MINUTE_MS) // break
	advance(MINUTE_MS) // work cycle 2
	advance(MINUTE_MS)
	assert.equal(session.phase, PHASES.DONE)
	assert.equal(finished, 1)
	assert.equal(session.remainingMs(), 0)
})

test('pause freezes the clock and resume continues from the same point', () => {
	const { session, advance } = harness({ work: 10, cycles: 2 })
	session.start()
	advance(4 * MINUTE_MS)
	assert.equal(session.pause(), true)
	const frozen = session.remainingMs()
	assert.equal(frozen, 6 * MINUTE_MS)
	advance(3 * MINUTE_MS)
	assert.equal(session.remainingMs(), frozen, 'paused clock must not move')
	assert.equal(session.phase, PHASES.WORK)
	assert.equal(session.resume(), true)
	advance(6 * MINUTE_MS)
	assert.equal(session.phase, PHASES.SHORT_BREAK)
})

test('pause is refused during a break', () => {
	const { session, advance } = harness({ cycles: 3 })
	session.start()
	advance(MINUTE_MS)
	assert.equal(session.phase, PHASES.SHORT_BREAK)
	assert.equal(session.canPause(), false)
	assert.equal(session.pause(), false)
	assert.equal(session.paused, false)
})

test('skip ends the break immediately', () => {
	const { session, advance } = harness({ cycles: 3 })
	session.start()
	advance(MINUTE_MS)
	assert.equal(session.phase, PHASES.SHORT_BREAK)
	session.skip()
	assert.equal(session.phase, PHASES.WORK)
	assert.equal(session.cycle, 2)
})

test('toggling pause twice returns to running', () => {
	const { session } = harness({ work: 5, cycles: 2 })
	session.start()
	session.togglePause()
	assert.equal(session.paused, true)
	session.togglePause()
	assert.equal(session.paused, false)
})

test('formatClock renders mm:ss', () => {
	assert.equal(formatClock(0), '00:00')
	assert.equal(formatClock(65 * 1000), '01:05')
	assert.equal(formatClock(30 * MINUTE_MS), '30:00')
})

test('settings are clamped and validated', () => {
	const clean = sanitize({ work: 0, shortBreak: 999, cycles: '3', unlockWord: '  ' })
	assert.equal(clean.work, 1)
	assert.equal(clean.shortBreak, 120)
	assert.equal(clean.cycles, 3)
	assert.equal(clean.unlockWord, DEFAULTS.unlockWord)

	assert.equal(validate({ work: 30, shortBreak: 5, longBreak: 20, cycles: 4 }).ok, true)
	const bad = validate({ work: 'x', shortBreak: 5, longBreak: 20, cycles: 400 })
	assert.equal(bad.ok, false)
	assert.ok(bad.errors.work)
	assert.ok(bad.errors.cycles)
})
