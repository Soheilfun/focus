'use strict'

const chip = document.getElementById('chip')
const clock = document.getElementById('clock')
const bar = document.getElementById('bar')
const dotsBox = document.getElementById('dots')
const hint = document.getElementById('hint')
const typedBox = document.getElementById('typed')

let renderedCycles = 0
let buffer = ''
let resetTimer = null
let words = { unlock: 'unlock', skip: 'skip' }
let announced = false

function renderCycleDots(state) {
	if (renderedCycles !== state.cycles) {
		dotsBox.innerHTML = ''
		for (let index = 0; index < state.cycles; index += 1) {
			dotsBox.appendChild(document.createElement('span'))
		}
		renderedCycles = state.cycles
	}
	const children = dotsBox.children
	for (let index = 0; index < children.length; index += 1) {
		children[index].classList.toggle('filled', index < state.cycle)
	}
}

function renderTyped() {
	typedBox.innerHTML = ''
	for (let index = 0; index < buffer.length; index += 1) {
		typedBox.appendChild(document.createElement('span'))
	}
}

function renderHint() {
	const parts = []
	if (words.skip) parts.push(`برای رد کردن استراحت عبارت ${words.skip} را تایپ کن`)
	parts.push(`برای بستن برنامه عبارت ${words.unlock} را تایپ کن`)
	hint.textContent = parts.join(' · ')
}

function render(state) {
	if (!state) return
	if (state.words) words = state.words
	if (!announced) {
		announced = true
		window.playChime('rest')
	}
	chip.textContent = state.phase === 'longBreak' ? 'استراحت بلند' : 'استراحت کوتاه'
	clock.textContent = window.formatClock(state.remainingMs)
	bar.style.width = `${Math.round(state.progress * 100)}%`
	renderCycleDots(state)
	renderHint()
}

function pushCharacter(character) {
	buffer = (buffer + character).slice(-24)
	renderTyped()
	if (resetTimer) clearTimeout(resetTimer)
	resetTimer = setTimeout(() => {
		buffer = ''
		renderTyped()
	}, 2200)

	const candidates = [words.unlock, words.skip].filter(Boolean)
	for (const candidate of candidates) {
		if (buffer.toLowerCase().endsWith(String(candidate).toLowerCase())) {
			buffer = ''
			renderTyped()
			window.focusLock.sendWord(candidate)
			return
		}
	}
}

document.addEventListener('keydown', (event) => {
	event.preventDefault()
	if (event.key === 'Backspace') {
		buffer = buffer.slice(0, -1)
		renderTyped()
		return
	}
	if (event.key && event.key.length === 1) pushCharacter(event.key)
})

document.addEventListener('contextmenu', (event) => event.preventDefault())

window.focusLock.onState(render)
window.focusLock.getState().then(render)
