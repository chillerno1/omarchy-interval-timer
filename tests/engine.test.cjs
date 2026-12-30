// node --test tests/
const { test } = require("node:test")
const assert = require("node:assert/strict")
const e = require("../app/Engine.js")

const T0 = 1_800_000_000_000
const s = (n) => T0 + n * 1000
const timer = (over) => e.cleanTimer({ id: "a", name: "A", times: [{ seconds: 90 }], ...over })

test("one key runs a timer that waits between rounds", () => {
  let run = e.press(e.ready(timer({ rounds: 2 })), s(0))
  assert.equal(run.phase, "counting")
  assert.equal(e.clockLeft(e.leftMs(run, s(0))), "1:30")
  assert.equal(e.tick(run, s(89.9)).ended, false)
  let out = e.tick(run, s(90.2))
  assert.equal(out.ended, true)
  assert.equal(out.run.phase, "waiting")
  assert.equal(e.roundText(out.run), "Round 1 of 2")
  assert.equal(e.nextText(out.run), "Next: round 2")
  assert.equal(e.endText(out.run), "Round 1 of 2 is over")
  // Since the end itself, not since it was noticed.
  assert.equal(e.clockPassed(e.sinceEndMs(out.run, s(132))), "0:42")
  run = e.press(out.run, s(132))
  assert.equal(run.round, 2)
  assert.equal(e.clockPassed(e.sinceEndMs(run, s(142))), "0:52")
  run = e.tick(run, s(222)).run
  assert.equal(run.phase, "done")
  assert.equal(e.endText(run), "All rounds are over")
  run = e.press(run, s(300))
  assert.deepEqual([run.phase, run.round], ["counting", 1])
})

test("no end keeps going", () => {
  let run = e.press(e.ready(timer({ rounds: 0 })), s(0))
  for (let i = 1; i <= 50; i++) {
    run = e.tick(run, s(i * 100)).run
    assert.equal(run.phase, "waiting")
    run = e.press(run, s(i * 100))
  }
  assert.equal(e.roundText(run), "Round 51")
})

test("a pause holds the time left", () => {
  let run = e.press(e.ready(timer()), s(0))
  run = e.press(run, s(30))
  assert.equal(run.phase, "paused")
  assert.equal(e.tick(run, s(500)).ended, false)
  assert.equal(e.clockLeft(e.leftMs(run, s(500))), "1:00")
  run = e.press(run, s(500))
  assert.equal(e.tick(run, s(559)).ended, false)
  assert.equal(e.tick(run, s(560)).ended, true)
})

test("several times that start by themselves do not drift", () => {
  const t = timer({ auto: true, rounds: 2, times: [{ name: "On", seconds: 40 }, { name: "Off", seconds: 20 }] })
  let run = e.press(e.ready(t), s(0))
  let out = e.tick(run, s(40.4))
  assert.deepEqual([out.ended, out.run.step, out.run.endsAt], [true, 1, s(60)])
  assert.equal(e.endText(out.run), "Off, round 1 has started")
  assert.equal(e.nextText(run), "Next: Off")
  out = e.tick(out.run, s(60.3))
  assert.deepEqual([out.run.round, out.run.step, out.run.endsAt], [2, 0, s(100)])
  // The computer slept through the rest: one signal, and done at the real end.
  out = e.tick(out.run, s(4000))
  assert.deepEqual([out.ended, out.run.phase, out.run.endedAt], [true, "done", s(120)])
})

test("next and again", () => {
  let run = e.press(e.ready(timer({ rounds: 2 })), s(0))
  run = e.skip(run, s(10))
  assert.deepEqual([run.round, run.phase, run.endsAt], [2, "counting", s(100)])
  run = e.restart(run, s(50))
  assert.deepEqual([run.round, run.endsAt], [2, s(140)])
  assert.equal(e.skip(run, s(60)).phase, "done")
})

test("a run comes back after the app was closed, but not the next day", () => {
  const counting = e.press(e.ready(timer()), s(0))
  assert.equal(e.restore({ run: counting, savedAt: s(0) }, s(30)).phase, "counting")
  assert.equal(e.restore({ run: counting, savedAt: s(0) }, s(120)).phase, "waiting")
  assert.equal(e.restore({ run: counting, savedAt: s(0) }, s(86400)), null)
  const long = e.press(e.ready(timer({ times: [{ seconds: 7200 }] })), s(0))
  assert.equal(e.restore({ run: long, savedAt: s(0) }, s(7000)).phase, "counting")
  assert.equal(e.restore({ run: { phase: "counting" }, savedAt: s(0) }, s(1)), null)
  assert.equal(e.restore(null, s(1)), null)
})

test("times as people write them", () => {
  for (const [text, seconds] of [["1:30", 90], ["90", 90], ["90s", 90], ["2m", 120], ["1h 5m", 3900], ["1:00:05", 3605],
    [" 45 ", 45], ["", 0], ["abc", 0], ["1:75", 0], ["0", 0], ["-5", 0], ["999999999", 0]])
    assert.equal(e.parseTime(text), seconds, text)
  assert.equal(e.clock(3605), "1:00:05")
  assert.equal(e.clock(5), "0:05")
})

test("a file edited by hand cannot break a timer", () => {
  assert.equal(e.cleanTimer({ name: "x", times: [] }), null)
  assert.equal(e.cleanTimer("x"), null)
  const t = e.cleanTimer({ name: "x", times: [{ seconds: "30" }, { seconds: -1 }], rounds: "many", sound: "loud" })
  assert.deepEqual([t.times.length, t.times[0].seconds, t.rounds, t.sound, t.notify], [1, 30, 0, "chime", true])
  assert.equal(e.timesText(e.exampleTimer()), "1:30")
  assert.equal(e.roundsText(e.exampleTimer()), "No end")
})
