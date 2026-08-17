'use strict'

const FIELDS = ['work', 'shortBreak', 'longBreak', 'cycles']
const inputs = {}
const errorBox = document.getElementById('error')
const presetsBox = document.getElementById('presets')
let presets = []

for (const field of FIELDS) {
	inputs[field] = document.getElementById(field)
}

function readValues() {
	const values = {}
	for (const field of FIELDS) {
		values[field] = Number(window.toLatinDigits(inputs[field].value))
	}
	return values
}

function writeValues(settings) {
	for (const field of FIELDS) {
		inputs[field].value = window.toPersianDigits(settings[field])
	}
	markActivePreset()
}

function markActivePreset() {
	const values = readValues()
	const buttons = presetsBox.querySelectorAll('.chip')
	buttons.forEach((button, index) => {
		const preset = presets[index]
		const matches =
			preset &&
			preset.work === values.work &&
			preset.shortBreak === values.shortBreak &&
			preset.longBreak === values.longBreak &&
			preset.cycles === values.cycles
		button.classList.toggle('active', Boolean(matches))
	})
}

function renderPresets() {
	presetsBox.innerHTML = ''
	for (const preset of presets) {
		const button = document.createElement('button')
		button.className = 'chip'
		button.type = 'button'
		button.textContent = preset.label
		button.addEventListener('click', () => {
			writeValues(preset)
			clearErrors()
		})
		presetsBox.appendChild(button)
	}
}

function clearErrors() {
	errorBox.textContent = ''
	for (const field of FIELDS) {
		inputs[field].closest('.field').classList.remove('invalid')
	}
}

function showErrors(errors) {
	clearErrors()
	const labels = {
		work: 'زمان کار',
		shortBreak: 'استراحت کوتاه',
		longBreak: 'استراحت بلند',
		cycles: 'تعداد دوره‌ها',
	}
	const messages = []
	for (const field of FIELDS) {
		if (!errors[field]) continue
		inputs[field].closest('.field').classList.add('invalid')
		messages.push(`${labels[field]}: ${window.toPersianDigits(errors[field])}`)
	}
	errorBox.textContent = messages.join(' · ')
}

async function start() {
	const values = readValues()
	const result = await window.focusLock.validate(values)
	if (!result.ok) {
		showErrors(result.errors)
		return
	}
	clearErrors()
	await window.focusLock.startSession(values)
}

async function init() {
	const [settings, loadedPresets] = await Promise.all([
		window.focusLock.getSettings(),
		window.focusLock.getPresets(),
	])
	presets = loadedPresets
	renderPresets()
	writeValues(settings)

	if (new URLSearchParams(window.location.search).get('done')) {
		document.getElementById('doneNote').hidden = false
	}

	document.getElementById('start').addEventListener('click', start)
	for (const field of FIELDS) {
		inputs[field].addEventListener('input', markActivePreset)
	}
	document.addEventListener('keydown', (event) => {
		if (event.key === 'Enter') start()
	})
	inputs.work.focus()
	inputs.work.select()
}

init()
