//@ pragma AppId interval-timer
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Engine.js" as Engine

// Interval Timer: one window with three views (list, run, edit). The look is
// Omarchy's: Commons and Ui beside this file are links to its shell's own
// theme tokens and controls.
ShellRoot {
  id: root

  property string view: "list"
  property var run: null
  property double now: Date.now()
  readonly property bool running: Engine.active(run)
  // The end of a time, until the next one starts: the whole window lights up.
  readonly property bool ended: !!run && (run.phase === "waiting" || run.phase === "done")

  // False until the first picture is up, so that it does not fade in from the
  // default colours.
  property bool shown: false
  Timer { running: window.visible; interval: 300; onTriggered: root.shown = true }

  // ---- keeping things -----------------------------------------------------

  Store {
    id: store
    onRestored: function(saved) {
      var back = Engine.restore(saved, Date.now())
      if (!back) return
      root.run = back
      root.view = "run"
    }
  }

  // Omarchy names the theme last, after its colours are in place.
  FileView {
    path: Commons.Color.stateHome + "/omarchy/current/theme.name"
    watchChanges: true
    printErrors: false
    onFileChanged: {
      reload()
      Commons.Color.colorsFile.reload()
      Commons.Color.shellFile.reload()
      Style.scheduleRefresh()
      root.drawIcon()
    }
  }

  function drawIcon() {
    Quickshell.execDetached([store.command, "icon"])
  }

  // ---- the run ------------------------------------------------------------

  function setRun(next) {
    root.now = Date.now()
    root.run = next
    store.saveRun(Engine.active(next) ? next : null)
  }

  function openTimer(timer) {
    if (!running || run.timer.id !== timer.id) setRun(Engine.ready(timer))
    view = "run"
  }

  function startTimer(timer) {
    openTimer(timer)
    if (run.phase === "ready") press()
  }

  function press() {
    if (!run) {
      if (store.timers.length > 0) openTimer(store.timers[Math.min(list.index, store.timers.length - 1)])
      else return
    }
    setRun(Engine.press(run, Date.now()))
  }

  function skip() { if (run) setRun(Engine.skip(run, Date.now())) }
  function restart() { if (run) setRun(Engine.restart(run, Date.now())) }
  function stop() {
    if (!run) return
    var latest = store.find(run.timer.id)
    setRun(latest ? Engine.ready(latest) : null)
    if (!latest) view = "list"
  }

  // Often enough for the bar to move evenly; once a time is over only the
  // seconds since then change.
  Timer {
    interval: root.run && root.run.phase === "counting" ? 100 : 250
    repeat: true
    running: root.running && root.run.phase !== "paused"
      && (window.visible || root.run.phase === "counting")
    onTriggered: {
      root.now = Date.now()
      var out = Engine.tick(root.run, root.now)
      if (!out.ended) return
      root.setRun(out.run)
      root.signalEnd()
      // Closed while it counted: it stayed for this signal only.
      if (!window.visible && out.run.phase !== "counting") leave.start()
    }
  }

  function signalEnd() {
    var timer = run.timer
    playSound(timer.sound)
    if (!timer.notify || (window.visible && content.Window.active)) return
    // One notification that changes, not a pile of them.
    var args = ["omarchy-notification-send", "-g", "\u{f051b}", "-u", "normal", "--transient", "-p"]
    if (notifier.last) args.push("-r", notifier.last)
    notifier.command = args.concat([timer.name, Engine.endText(run), "--exec", store.command])
    notifier.running = true
  }

  Process {
    id: notifier
    property string last: ""
    stdout: StdioCollector { onStreamFinished: notifier.last = text.trim() }
  }

  function playSound(name) {
    if (name !== "none") Quickshell.execDetached(["pw-play", Quickshell.shellPath("sounds/" + name + ".oga")])
  }

  // ---- open and close -----------------------------------------------------

  // bin/interval-timer talks to a running app through this.
  IpcHandler {
    target: "app"
    function open(): void { window.visible = true }
    function press(): void { root.press() }
    function quit(): void { Qt.quit() }
  }

  Timer { id: leave; interval: 1500; onTriggered: if (!window.visible) Qt.quit() }

  FloatingWindow {
    id: window
    title: "Interval Timer"
    implicitWidth: Style.space(760)
    implicitHeight: Style.space(520)
    minimumSize: Qt.size(Style.space(300), Style.space(220))
    color: Commons.Color.background

    // A countdown goes on without the window, to give its signal.
    onVisibleChanged: if (!visible && !(root.run && root.run.phase === "counting")) Qt.quit()

    // A person who looks at a timer from a distance touches nothing for a
    // while. Not for ever: a run that nobody goes on with lets the screen lock.
    IdleInhibitor {
      window: window
      enabled: root.running && (root.run.phase === "counting"
        || (root.ended && root.now - root.run.endedAt < 15 * 60 * 1000))
    }

    Rectangle {
      id: content
      anchors.fill: parent
      color: root.view === "run" && root.ended ? Commons.Color.accent : Commons.Color.background
      Behavior on color {
        enabled: root.shown
        ColorAnimation { duration: Style.duration(200) }
      }

      TimerList {
        id: list
        anchors.fill: parent
        visible: root.view === "list"
        app: root
        timers: store.timers
        problem: store.problem
        onOpened: function(timer) { root.openTimer(timer) }
        onStarted: function(timer) { root.startTimer(timer) }
        onEdited: function(timer) { edit.load(timer); root.view = "edit" }
        onRemoved: function(timer) {
          store.remove(timer.id)
          if (root.run && root.run.timer.id === timer.id) root.setRun(null)
        }
        onClosed: window.visible = false
      }

      RunView {
        anchors.fill: parent
        visible: root.view === "run" && !!root.run
        app: root
        onBack: {
          list.select(root.run.timer.id)
          root.view = "list"
        }
      }

      EditView {
        id: edit
        anchors.fill: parent
        visible: root.view === "edit"
        onSaved: function(timer) {
          store.put(timer)
          // A run that has not started yet takes the change at once.
          if (root.run && root.run.phase === "ready" && root.run.timer.id === timer.id) root.setRun(Engine.ready(timer))
          list.select(timer.id)
          root.view = "list"
        }
        onBack: root.view = "list"
        onSoundPicked: function(name) { root.playSound(name) }
      }
    }
  }

  Component.onCompleted: {
    // The theme before the window: the shell reads it beside its first frame,
    // which a light theme would show as a dark flash.
    Commons.Color.colorsFile.waitForJob()
    Commons.Color.shellFile.waitForJob()
    Commons.Color.userShellFile.waitForJob()
    drawIcon()
    if (Quickshell.env("INTERVAL_TIMER_PRESS") === "1") press()
  }
}
