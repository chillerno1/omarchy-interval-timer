// The timing rules, apart from the windows: every function takes the present
// time and gives back a new state, so tests can run hours in no time.
//
// A timer:  { id, name, times: [{ name, seconds }], rounds, auto, sound, notify }
//           rounds 0 means no end; auto starts the next time without a key.
// A run:    { timer, round, step, phase, endsAt, left, endedAt }
//           phase is ready, counting, paused, waiting (for a key) or done.
//           Times of day are milliseconds, so a sleep or a slow frame never
//           makes a countdown late.

var MAX_SECONDS = 99 * 3600 + 59 * 60 + 59
var MAX_ROUNDS = 999
var SOUNDS = ["chime", "bell", "beeps", "none"]

function copy(run, changes) {
  var out = {}
  for (var key in run) out[key] = run[key]
  for (var changed in changes) out[changed] = changes[changed]
  return out
}

// ---- timers ---------------------------------------------------------------

// What the file says, made safe: a hand-edited value that cannot work gets a
// default, and a timer without a usable time is left out.
function cleanTimer(raw) {
  if (!raw || typeof raw !== "object") return null
  var times = []
  var given = Array.isArray(raw.times) ? raw.times : []
  for (var i = 0; i < given.length; i++) {
    var seconds = Math.round(Number(given[i] && given[i].seconds))
    if (!(seconds >= 1)) continue
    times.push({ name: String(given[i].name || ""), seconds: Math.min(seconds, MAX_SECONDS) })
  }
  if (times.length === 0) return null
  var rounds = Math.round(Number(raw.rounds))
  return {
    id: String(raw.id || newId()),
    name: String(raw.name || "Timer"),
    times: times,
    rounds: rounds >= 1 ? Math.min(rounds, MAX_ROUNDS) : 0,
    auto: raw.auto === true,
    sound: SOUNDS.indexOf(raw.sound) >= 0 ? raw.sound : "chime",
    notify: raw.notify !== false
  }
}

function newId() {
  return Date.now().toString(36) + Math.floor(Math.random() * 1e6).toString(36)
}

function exampleTimer() {
  return cleanTimer({ id: "example", name: "Break between rounds", times: [{ seconds: 90 }] })
}

// ---- a run ----------------------------------------------------------------

function ready(timer) {
  return { timer: timer, round: 1, step: 0, phase: "ready", endsAt: 0, left: 0, endedAt: 0 }
}

function stepMs(run) {
  return run.timer.times[run.step].seconds * 1000
}

// The place after this one, or null after the last time of the last round.
function nextPlace(run) {
  if (run.step + 1 < run.timer.times.length) return { round: run.round, step: run.step + 1 }
  if (run.timer.rounds > 0 && run.round >= run.timer.rounds) return null
  return { round: run.round + 1, step: 0 }
}

function count(run, from) {
  return copy(run, { phase: "counting", endsAt: from + stepMs(run), left: 0 })
}

// The one key: start, hold, go on, or start the next one.
function press(run, now) {
  if (run.phase === "ready") return count(run, now)
  if (run.phase === "counting") return copy(run, { phase: "paused", left: Math.max(0, run.endsAt - now) })
  if (run.phase === "paused") return copy(run, { phase: "counting", endsAt: now + run.left, left: 0 })
  if (run.phase === "waiting") return count(copy(run, nextPlace(run)), now)
  return count(copy(ready(run.timer), { endedAt: run.endedAt }), now)
}

// End this one now and start the next, without a signal.
function skip(run, now) {
  if (run.phase === "waiting" || run.phase === "ready" || run.phase === "done") return press(run, now)
  var place = nextPlace(run)
  if (!place) return copy(run, { phase: "done", endedAt: now, left: 0 })
  return count(copy(run, { round: place.round, step: place.step, endedAt: now }), now)
}

function restart(run, now) {
  if (run.phase === "ready") return run
  return count(run, now)
}

// Move the run on to the present time. `ended` says that at least one time
// ran out, so the caller gives one signal, also after a sleep that spanned many.
function tick(run, now) {
  var ended = false
  while (run.phase === "counting" && now >= run.endsAt) {
    ended = true
    var at = run.endsAt
    var place = nextPlace(run)
    if (!place) run = copy(run, { phase: "done", endedAt: at })
    else if (!run.timer.auto) run = copy(run, { phase: "waiting", endedAt: at })
    // From the end and not from now, so that many rounds do not drift.
    else run = count(copy(run, { round: place.round, step: place.step, endedAt: at }), at)
  }
  return { run: run, ended: ended }
}

function active(run) {
  return !!run && run.phase !== "ready"
}

function leftMs(run, now) {
  if (run.phase === "counting") return Math.max(0, run.endsAt - now)
  if (run.phase === "paused") return run.left
  if (run.phase === "ready") return stepMs(run)
  return 0
}

function sinceEndMs(run, now) {
  return run.endedAt > 0 ? Math.max(0, now - run.endedAt) : -1
}

// A run from the last time the app was open is still wanted when it was
// touched within the hour; after that it is over.
var KEEP_MS = 3600 * 1000

function restore(saved, now) {
  if (!saved || !saved.run) return null
  var timer = cleanTimer(saved.run.timer)
  var run = saved.run
  if (!timer || !(run.step >= 0 && run.step < timer.times.length) || !(run.round >= 1)) return null
  if (["counting", "paused", "waiting", "done"].indexOf(run.phase) < 0) return null
  run = copy(run, { timer: timer })
  var until = run.phase === "counting" ? Math.max(run.endsAt, saved.savedAt) : saved.savedAt
  if (!(now - until < KEEP_MS)) return null
  return tick(run, now).run
}

// ---- words ----------------------------------------------------------------

function two(n) {
  return (n < 10 ? "0" : "") + n
}

function clock(seconds) {
  var h = Math.floor(seconds / 3600)
  var m = Math.floor(seconds / 60) % 60
  var s = seconds % 60
  return h > 0 ? h + ":" + two(m) + ":" + two(s) : m + ":" + two(s)
}

// Time left rounds up and time passed rounds down, so 1:30 shows for its whole
// first second and 0:00 is the end.
function clockLeft(ms) { return clock(Math.ceil(ms / 1000)) }
function clockPassed(ms) { return clock(Math.floor(ms / 1000)) }

// "1:30", "90", "90s", "2m", "1h 5m" in seconds; 0 when it is none of these.
function parseTime(text) {
  var t = String(text || "").trim().toLowerCase()
  var seconds = 0
  if (/^\d+(:[0-5]?\d){1,2}$/.test(t)) {
    var parts = t.split(":")
    for (var i = 0; i < parts.length; i++) seconds = seconds * 60 + Number(parts[i])
  } else if (/^\d+$/.test(t)) {
    seconds = Number(t)
  } else {
    var m = t.match(/^(?:(\d+)\s*h)?\s*(?:(\d+)\s*m(?:in)?)?\s*(?:(\d+)\s*s(?:ec)?)?$/)
    if (!t || !m) return 0
    seconds = Number(m[1] || 0) * 3600 + Number(m[2] || 0) * 60 + Number(m[3] || 0)
  }
  return seconds <= MAX_SECONDS ? seconds : 0
}

function timesText(timer) {
  return timer.times.map(function(t) { return (t.name ? t.name + " " : "") + clock(t.seconds) }).join(" + ")
}

function roundsText(timer) {
  if (timer.rounds === 0) return "No end"
  return timer.rounds + (timer.rounds === 1 ? " round" : " rounds")
}

function roundText(run) {
  return "Round " + run.round + (run.timer.rounds > 0 ? " of " + run.timer.rounds : "")
}

// What comes after this time.
function nextText(run) {
  var place = nextPlace(run)
  if (!place) return "Last round"
  var name = run.timer.times[place.step].name
  if (place.step === 0) return "Next: round " + place.round
  return "Next: " + (name || "time " + (place.step + 1))
}

// What has just ended, for the notification. A run that goes on by itself
// says what has started.
function endText(run) {
  if (run.phase === "done") return "All rounds are over"
  var name = run.timer.times[run.step].name
  if (run.phase === "waiting") return (name ? name + ", round " + run.round : roundText(run)) + " is over"
  return (name ? name + ", round " + run.round : roundText(run)) + " has started"
}

if (typeof module !== "undefined") {
  module.exports = {
    cleanTimer: cleanTimer, exampleTimer: exampleTimer, ready: ready, press: press, skip: skip,
    restart: restart, tick: tick, restore: restore, leftMs: leftMs, sinceEndMs: sinceEndMs,
    clock: clock, clockLeft: clockLeft, clockPassed: clockPassed, parseTime: parseTime,
    timesText: timesText, roundsText: roundsText, roundText: roundText, nextText: nextText, endText: endText
  }
}
