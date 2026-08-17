'use strict'

const dot = document.getElementById('dot')
const phaseLabel = document.getElementById('phase')
const clock = document.getElementById('clock')
const bar = document.getElementById('bar')
const dotsBox = document.getElementById('dots')
const hint = document.getElementById('hint')
const pauseButton = document.getElementById('pause')

let lastPhase = null
let renderedCycles = 0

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

function render(state) {
	if (!state) return

	if (lastPhase && lastPhase !== state.phase) {
		window.playChime(state.phase === 'work' ? 'work' : 'rest')
	}
	lastPhase = state.phase

	const cycleText = `دورهٔ ${window.toPersianDigits(Math.max(1, state.cycle))} از ${window.toPersianDigits(state.cycles)}`
	phaseLabel.textContent = state.paused ? `متوقف · ${cycleText}` : `در حال کار · ${cycleText}`
	clock.textContent = window.formatClock(state.remainingMs)
	clock.style.opacity = state.paused ? '0.45' : '1'
	dot.style.opacity = state.paused ? '0.35' : '1'
	bar.style.width = `${Math.round(state.progress * 100)}%`
	pauseButton.textContent = state.paused ? '▶' : '⏸'
	pauseButton.title = state.paused ? 'ادامه (Space)' : 'توقف موقت (Space)'
	hint.textContent = state.paused
		? 'Space یا ▶ برای ادامه'
		: 'Space توقف موقت · ⚙ تغییر زمان‌ها'
	renderCycleDots(state)
}

pauseButton.addEventListener('click', () => window.focusLock.togglePause())
document.getElementById('setup').addEventListener('click', () => window.focusLock.openSetup())
document.getElementById('quit').addEventListener('click', () => window.focusLock.quit())

document.addEventListener('keydown', (event) => {
	if (event.code === 'Space' || event.key === ' ') {
		event.preventDefault()
		window.focusLock.togglePause()
	}
})

window.focusLock.onState(render)
window.focusLock.getState().then(render)
