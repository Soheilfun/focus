'use strict'

/** Settings loading, validation and persistence. No Electron imports here. */

const fs = require('node:fs')
const path = require('node:path')

const DEFAULTS = Object.freeze({
	work: 30,
	shortBreak: 5,
	longBreak: 20,
	cycles: 4,
	longBreakEvery: 4,
	unlockWord: 'unlock',
	skipWord: 'skip',
})

const LIMITS = Object.freeze({
	work: { min: 1, max: 240 },
	shortBreak: { min: 1, max: 120 },
	longBreak: { min: 1, max: 240 },
	cycles: { min: 1, max: 24 },
	longBreakEvery: { min: 0, max: 24 },
})

const PRESETS = Object.freeze([
	{ label: '۲۵/۵', work: 25, shortBreak: 5, longBreak: 15, cycles: 4 },
	{ label: '۳۰/۵', work: 30, shortBreak: 5, longBreak: 20, cycles: 4 },
	{ label: '۴۵/۱۰', work: 45, shortBreak: 10, longBreak: 25, cycles: 3 },
	{ label: '۵۰/۱۰', work: 50, shortBreak: 10, longBreak: 30, cycles: 3 },
])

function clampNumber(value, fallback, limit) {
	const parsed = Number(value)
	if (!Number.isFinite(parsed)) return fallback
	const rounded = Math.round(parsed)
	return Math.min(limit.max, Math.max(limit.min, rounded))
}

/** Returns a valid settings object, clamping anything out of range. */
function sanitize(input) {
	const source = input && typeof input === 'object' ? input : {}
	const result = {
		work: clampNumber(source.work, DEFAULTS.work, LIMITS.work),
		shortBreak: clampNumber(source.shortBreak, DEFAULTS.shortBreak, LIMITS.shortBreak),
		longBreak: clampNumber(source.longBreak, DEFAULTS.longBreak, LIMITS.longBreak),
		cycles: clampNumber(source.cycles, DEFAULTS.cycles, LIMITS.cycles),
		longBreakEvery: clampNumber(source.longBreakEvery, DEFAULTS.longBreakEvery, LIMITS.longBreakEvery),
		unlockWord: typeof source.unlockWord === 'string' && source.unlockWord.trim() ? source.unlockWord.trim() : DEFAULTS.unlockWord,
		skipWord: typeof source.skipWord === 'string' ? source.skipWord.trim() : DEFAULTS.skipWord,
	}
	return result
}

/** Field level check used by the welcome screen so it can show Persian errors. */
function validate(input) {
	const errors = {}
	const fields = ['work', 'shortBreak', 'longBreak', 'cycles']
	for (const field of fields) {
		const raw = input ? input[field] : undefined
		const parsed = Number(raw)
		const limit = LIMITS[field]
		if (!Number.isFinite(parsed) || Math.round(parsed) !== parsed) {
			errors[field] = 'عدد صحیح وارد کن'
			continue
		}
		if (parsed < limit.min || parsed > limit.max) {
			errors[field] = `مقدار باید بین ${limit.min} و ${limit.max} باشد`
		}
	}
	return { ok: Object.keys(errors).length === 0, errors }
}

function load(filePath) {
	try {
		const raw = fs.readFileSync(filePath, 'utf8')
		return sanitize(JSON.parse(raw))
	} catch {
		return sanitize(DEFAULTS)
	}
}

function save(filePath, settings) {
	const clean = sanitize(settings)
	try {
		fs.mkdirSync(path.dirname(filePath), { recursive: true })
		fs.writeFileSync(filePath, JSON.stringify(clean, null, 2), 'utf8')
	} catch {
		// Settings are a convenience: never crash the app because of disk issues.
	}
	return clean
}

module.exports = { DEFAULTS, LIMITS, PRESETS, sanitize, validate, load, save }
