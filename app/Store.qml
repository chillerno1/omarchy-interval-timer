import QtQuick
import Quickshell
import Quickshell.Io
import "Engine.js" as Engine

// The timers, in ~/.config/interval-timer/timers.json, and the run that is
// going on, in ~/.local/state/interval-timer/run.json.
Scope {
  id: root

  property var timers: []
  // Set when the file is there but cannot be read; nothing is written then, so
  // the app never replaces timers that only have a comma too many.
  property string problem: ""
  readonly property string command: Quickshell.env("INTERVAL_TIMER_COMMAND") || "interval-timer"
  readonly property string home: Quickshell.env("HOME")

  signal restored(var saved)

  function find(id) {
    for (var i = 0; i < timers.length; i++) if (timers[i].id === id) return timers[i]
    return null
  }

  function put(timer) {
    var next = timers.slice()
    var at = next.findIndex(function(t) { return t.id === timer.id })
    if (at >= 0) next[at] = timer
    else next.push(timer)
    save(next)
  }

  function remove(id) {
    save(timers.filter(function(t) { return t.id !== id }))
  }

  function save(next) {
    timers = next
    if (!problem) timersFile.setText(JSON.stringify({ timers: next }, null, 2) + "\n")
  }

  function saveRun(run) {
    runFile.setText(run ? JSON.stringify({ savedAt: Date.now(), run: run }) + "\n" : "")
  }

  function load(raw) {
    try {
      var given = JSON.parse(raw).timers
      if (!Array.isArray(given)) throw new Error("it has no list of timers")
      problem = ""
      timers = given.map(Engine.cleanTimer).filter(function(t) { return t !== null })
    } catch (e) {
      problem = String(e.message || e)
    }
  }

  FileView {
    id: timersFile
    path: (Quickshell.env("XDG_CONFIG_HOME") || root.home + "/.config") + "/interval-timer/timers.json"
    blockLoading: true
    printErrors: false
    onLoaded: root.load(text())
    onLoadFailed: function(error) {
      if (error === FileViewError.FileNotFound) root.save([Engine.exampleTimer()])
      else root.problem = "it cannot be opened"
    }
    onSaveFailed: root.problem = "it cannot be written"
  }

  FileView {
    id: runFile
    path: (Quickshell.env("XDG_STATE_HOME") || root.home + "/.local/state") + "/interval-timer/run.json"
    blockLoading: true
    printErrors: false
  }

  readonly property string timersPath: timersFile.path

  Component.onCompleted: {
    timersFile.text()
    var raw = runFile.text()
    if (!raw) return
    try { root.restored(JSON.parse(raw)) } catch (e) { /* half a file is no run */ }
  }
}
