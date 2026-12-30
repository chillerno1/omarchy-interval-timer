import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Engine.js" as Engine

FocusScope {
  id: root

  property var app
  property var timers: []
  property string problem: ""
  property int index: 0
  readonly property var current: timers[index] || null

  signal opened(var timer)
  signal started(var timer)
  signal edited(var timer)
  signal removed(var timer)
  signal closed()

  function select(id) {
    var at = timers.findIndex(function(t) { return t.id === id })
    if (at >= 0) index = at
  }

  function move(delta) {
    index = Math.max(0, Math.min(timers.length - 1, index + delta))
    view.positionViewAtIndex(index, ListView.Contain)
  }

  function act(name) {
    if (name === "new") { if (!problem) edited(null) }
    else if (!current) return
    else if (name === "open") opened(current)
    else if (name === "start") started(current)
    else if (name === "edit") edited(current)
    else if (name === "delete") { confirm.selectedIndex = 1; confirm.opened = true }
  }

  onTimersChanged: index = Math.max(0, Math.min(timers.length - 1, index))
  onVisibleChanged: if (visible) keys.forceActiveFocus()
  Component.onCompleted: if (visible) keys.forceActiveFocus()

  Item {
    id: keys
    anchors.fill: parent
    focus: true
    Keys.onPressed: function(event) {
      event.accepted = true
      if (confirm.handleKey(event)) return
      if (confirm.opened) return
      switch (event.key) {
        case Qt.Key_Up: case Qt.Key_K: root.move(-1); break
        case Qt.Key_Down: case Qt.Key_J: root.move(1); break
        case Qt.Key_Home: root.move(-root.timers.length); break
        case Qt.Key_End: root.move(root.timers.length); break
        case Qt.Key_Space: if (!event.isAutoRepeat) root.act("start"); break
        case Qt.Key_Return: case Qt.Key_Enter: root.act("open"); break
        case Qt.Key_N: root.act("new"); break
        case Qt.Key_E: root.act("edit"); break
        case Qt.Key_D: case Qt.Key_Delete: root.act("delete"); break
        case Qt.Key_Escape: root.closed(); break
        default: event.accepted = false
      }
    }
  }

  PanelSectionHeader {
    id: header
    anchors { left: parent.left; top: parent.top; margins: Style.spacing.panelPadding }
    text: "Timers"
    fontSize: Style.font.body
  }

  ListView {
    id: view
    objectName: "timers"
    anchors {
      left: parent.left; right: parent.right; top: header.bottom; bottom: footer.top
      margins: Style.spacing.panelPadding
      topMargin: Style.spacing.xl
    }
    clip: true
    spacing: Style.spacing.sm
    boundsBehavior: Flickable.StopAtBounds
    model: root.timers

    delegate: CursorSurface {
      id: row
      required property var modelData
      required property int index
      readonly property var run: root.app.running && root.app.run.timer.id === modelData.id ? root.app.run : null

      width: view.width
      height: Style.space(56)
      hasCursor: root.index === index
      bordered: true

      Column {
        anchors { left: parent.left; right: live.left; verticalCenter: parent.verticalCenter }
        anchors.leftMargin: Style.space(14)
        anchors.rightMargin: Style.space(12)
        spacing: Style.spacing.xs

        Text {
          width: parent.width
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: modelData.name
          color: row.hasCursor ? Commons.Color.menu.selectedText : Commons.Color.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.title
        }
        Text {
          width: parent.width
          elide: Text.ElideRight
          textFormat: Text.PlainText
          text: Engine.timesText(modelData) + "  ·  " + Engine.roundsText(modelData)
          color: Util.mix(Commons.Color.foreground, Commons.Color.background, 0.25)
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
      }

      Column {
        id: live
        anchors { right: parent.right; rightMargin: Style.space(14); verticalCenter: parent.verticalCenter }
        visible: !!row.run
        width: visible ? implicitWidth : 0
        spacing: Style.spacing.xs

        Text {
          anchors.right: parent.right
          textFormat: Text.PlainText
          text: !row.run ? "" : root.app.ended ? Engine.clockPassed(Engine.sinceEndMs(row.run, root.app.now))
            : Engine.clockLeft(Engine.leftMs(row.run, root.app.now))
          color: Commons.Color.accent
          font.family: Style.font.family
          font.pixelSize: Style.font.heading
          font.bold: true
        }
        Text {
          anchors.right: parent.right
          textFormat: Text.PlainText
          text: !row.run ? "" : root.app.ended ? "since it ended" : row.run.phase === "paused" ? "paused" : "left"
          color: Util.mix(Commons.Color.foreground, Commons.Color.background, 0.25)
          font.family: Style.font.family
          font.pixelSize: Style.font.bodySmall
        }
      }

      MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onPositionChanged: root.index = row.index
        onClicked: root.opened(modelData)
      }
    }
  }

  Text {
    anchors { left: view.left; right: view.right; top: view.top }
    visible: root.problem !== "" || root.timers.length === 0
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.problem !== "" ? "The file with your timers cannot be used: " + root.problem
        + ".\n\nCorrect or remove ~/.config/interval-timer/timers.json, then open the app again. The app does not change the file until then."
      : "No timers yet. Press N to make one."
    color: root.problem !== "" ? Commons.Color.urgent : Commons.Color.foreground
    font.family: Style.font.family
    font.pixelSize: Style.font.body
  }

  KeyHints {
    id: footer
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Style.spacing.panelPadding }
    hints: {
      var all = []
      if (root.current) {
        if (root.timers.length > 1) all.push({ key: "↑↓", label: "Select", act: function() { root.move(root.index === root.timers.length - 1 ? -root.timers.length : 1) } })
        var same = root.app.running && root.app.run.timer.id === root.current.id
        if (!same) all.push({ key: "Space", label: "Start", act: function() { root.act("start") } })
        all.push({ key: "Enter", label: "Open", act: function() { root.act("open") } })
      }
      if (!root.problem) all.push({ key: "N", label: "New", act: function() { root.act("new") } })
      if (root.current) {
        all.push({ key: "E", label: "Edit", act: function() { root.act("edit") } })
        all.push({ key: "D", label: "Delete", act: function() { root.act("delete") } })
      }
      all.push({ key: "Esc", label: "Close", act: function() { root.closed() } })
      return all
    }
  }

  ConfirmDialog {
    id: confirm
    anchors.fill: parent
    message: root.current ? "Delete “" + root.current.name + "”?" : ""
    cancelText: "Keep"
    confirmText: "Delete"
    onCanceled: { opened = false; keys.forceActiveFocus() }
    onConfirmed: { opened = false; keys.forceActiveFocus(); root.removed(root.current) }
  }
}
