'use strict'

/** Small shared helpers for Persian digits, clocks and sounds. */

const PERSIAN_DIGITS = ['۰', '۱', '۲', '۳', '۴', '۵', '۶', '۷', '۸', '۹']

window.toPersianDigits = function toPersianDigits(value) {
	return String(value).replace(/[0-9]/g, (digit) => PERSIAN_DIGITS[Number(digit)])
}

window.toLatinDigits = function toLatinDigits(value) {
	return String(value)
		.replace(/[\u06F0-\u06F9]/g, (digit) => String(digit.charCodeAt(0) - 0x06f0))
		.replace(/[\u0660-\u0669]/g, (digit) => String(digit.charCodeAt(0) - 0x0660))
		.trim()
}

window.formatClock = function formatClock(ms) {
	const totalSeconds = Math.max(0, Math.ceil(Number(ms) / 1000))
	const minutes = Math.floor(totalSeconds / 60)
	const seconds = totalSeconds % 60
	const text = String(minutes).padStart(2, '0') + ':' + String(seconds).padStart(2, '0')
	return window.toPersianDigits(text)
}

/** Short chime used when a phase ends. No audio files needed. */
window.playChime = function playChime(kind) {
	try {
		const AudioContextClass = window.AudioContext || window.webkitAudioContext
		if (!AudioContextClass) return
		const context = new AudioContextClass()
		const notes = kind === 'rest' ? [660, 520] : [520, 700]
		notes.forEach((frequency, index) => {
			const oscillator = context.createOscillator()
			const gain = context.createGain()
			const startAt = context.currentTime + index * 0.22
			oscillator.type = 'sine'
			oscillator.frequency.value = frequency
			gain.gain.setValueAtTime(0.0001, startAt)
			gain.gain.exponentialRampToValueAtTime(0.22, startAt + 0.04)
			gain.gain.exponentialRampToValueAtTime(0.0001, startAt + 0.2)
			oscillator.connect(gain)
			gain.connect(context.destination)
			oscillator.start(startAt)
			oscillator.stop(startAt + 0.22)
		})
		setTimeout(() => context.close().catch(() => {}), 900)
	} catch {
		// Sound is optional.
	}
}
