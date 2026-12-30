import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Engine.js" as Engine

// One timer, to be read from across the room: the time takes all the width or
// height that the window has.
FocusScope {
  id: root

  property var app
  readonly property var run: app.run || Engine.ready(Engine.exampleTimer())
  readonly property string phase: run.phase
  readonly property bool ended: app.ended
  readonly property color ink: ended ? Commons.Color.background : Commons.Color.foreground
  readonly property color quiet: ended ? ink : Util.mix(Commons.Color.foreground, Commons.Color.background, 0.25)
  readonly property var place: run.timer.times[run.step]
  readonly property double since: Engine.sinceEndMs(run, app.now)
  readonly property string nextWord: run.timer.times.length > 1 ? "Next" : "Next round"

  signal back()

  onVisibleChanged: if (visible) keys.forceActiveFocus()
  Component.onCompleted: if (visible) keys.forceActiveFocus()

  Item {
    id: keys
    anchors.fill: parent
    focus: true
    Keys.onPressed: function(event) {
      event.accepted = true
      // A key held down is one press.
      if (event.isAutoRepeat) return
      switch (event.key) {
        case Qt.Key_Space: case Qt.Key_Return: case Qt.Key_Enter: root.app.press(); break
        case Qt.Key_N: root.app.skip(); break
        case Qt.Key_R: root.app.restart(); break
        case Qt.Key_S: root.app.stop(); break
        case Qt.Key_Escape: case Qt.Key_Backspace: root.back(); break
        default: event.accepted = false
      }
    }
  }

  // The names, at the top.
  Item {
    id: names
    anchors { left: parent.left; right: parent.right; top: parent.top; margins: Style.spacing.panelPadding }
    height: timerName.implicitHeight
    readonly property real gap: root.place.name ? Math.round(root.small * 0.6) : 0

    Text {
      id: timerName
      width: Math.min(implicitWidth, names.width - stepName.implicitWidth - names.gap)
      elide: Text.ElideRight
      textFormat: Text.PlainText
      text: root.run.timer.name
      color: root.quiet
      font.family: Style.font.family
      font.pixelSize: root.small
    }
    Text {
      id: stepName
      x: timerName.width + names.gap
      textFormat: Text.PlainText
      text: root.place.name
      color: root.ended ? root.ink : Commons.Color.accent
      font.family: Style.font.family
      font.pixelSize: root.small
      font.bold: true
    }
  }

  readonly property string bigText: ended ? Engine.clockPassed(since) : Engine.clockLeft(Engine.leftMs(run, app.now))
  // A monospace digit is 0.6 of its height wide. Sized for the longest text of
  // this time, so the digits do not jump when 10:00 becomes 9:59.
  readonly property int bigCells: Math.max(bigText.length, ended ? 4 : Engine.clock(place.seconds).length)
  // Not less the height of the names, which follows from the size itself.
  readonly property real roomHeight: footer.y - Style.spacing.panelPadding
  readonly property int bigSize: Math.max(Style.font.displayLarge,
    Math.floor(Math.min((width - Style.spacing.panelPadding * 2) / (bigCells * 0.6), roomHeight * 0.5)))
  readonly property int small: Math.max(Style.font.title, Math.round(bigSize * 0.12))

  Column {
    id: middle
    anchors { left: parent.left; right: parent.right; margins: Style.spacing.panelPadding }
    y: names.y + names.height + Math.round((root.roomHeight - names.height - height) / 2)
    spacing: Math.round(root.bigSize * 0.06)

    Text {
      objectName: "big"
      anchors.horizontalCenter: parent.horizontalCenter
      // The line box has air for accents that digits do not need.
      height: Math.round(root.bigSize * 1.0)
      verticalAlignment: Text.AlignVCenter
      textFormat: Text.PlainText
      text: root.bigText
      color: root.phase === "paused" ? root.quiet : root.ink
      font.family: Style.font.family
      font.pixelSize: root.bigSize
      font.bold: true
      renderType: Text.QtRendering
    }

    Text {
      anchors.horizontalCenter: parent.horizontalCenter
      textFormat: Text.PlainText
      text: {
        switch (root.phase) {
          case "ready": return "Ready"
          case "counting": return "Time left"
          case "paused": return "Paused"
          case "waiting": return "Since " + (root.place.name || "it") + " ended"
          default: return "All rounds are over"
        }
      }
      color: root.quiet
      font.family: Style.font.family
      font.pixelSize: root.small
    }

    // What is left of this time.
    Rectangle {
      width: parent.width
      height: Math.max(Style.space(4), Math.round(root.bigSize * 0.03))
      radius: Style.cornerRadius > 0 ? height / 2 : 0
      color: Util.alpha(root.ink, 0.12)

      Rectangle {
        height: parent.height
        radius: parent.radius
        width: parent.width * (root.ended ? 0 : Engine.leftMs(root.run, root.app.now) / (root.place.seconds * 1000))
        color: root.phase === "paused" ? root.quiet : Commons.Color.accent
      }
    }

    Item {
      width: parent.width
      height: Math.max(round.height, last.height)

      Text {
        id: round
        textFormat: Text.PlainText
        text: Engine.roundText(root.run)
        color: root.ink
        font.family: Style.font.family
        font.pixelSize: root.small
        font.bold: true
      }
      Text {
        id: last
        anchors.right: parent.right
        width: parent.width - round.width - Style.space(16)
        horizontalAlignment: Text.AlignRight
        elide: Text.ElideRight
        textFormat: Text.PlainText
        text: root.phase === "done" ? ""
          : root.phase !== "waiting" && root.since >= 0 ? "Last end " + Engine.clockPassed(root.since) + " ago"
          : Engine.nextText(root.run)
        color: root.quiet
        font.family: Style.font.family
        font.pixelSize: root.small
      }
    }
  }

  KeyHints {
    id: footer
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Style.spacing.panelPadding }
    foreground: root.ink
    hints: {
      var app = root.app
      var space = { ready: "Start", counting: "Pause", paused: "Go on", waiting: "Start next", done: "Start again" }[root.phase]
      var all = [{ key: "Space", label: space, act: app.press }]
      if (root.phase === "counting" || root.phase === "paused") {
        all.push({ key: "N", label: root.nextWord, act: app.skip })
        all.push({ key: "R", label: "Restart", act: app.restart })
      }
      if (root.phase !== "ready") all.push({ key: "S", label: "Stop", act: app.stop })
      all.push({ key: "Esc", label: "Timers", act: function() { root.back() } })
      return all
    }
  }
}
