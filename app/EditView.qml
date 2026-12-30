import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Engine.js" as Engine

// The set-up of one timer. Tab and the up and down keys go from field to
// field; nothing is kept until it is saved.
FocusScope {
  id: root

  property string timerId: ""
  property bool isNew: true
  property string original: ""
  property bool auto: false
  property string sound: "chime"
  property bool notify: true
  // The first field that cannot be saved as it is, and what is wrong with it.
  property var wrong: null

  signal saved(var timer)
  signal back()
  signal soundPicked(string name)

  readonly property bool narrow: width < Style.space(520)
  readonly property color quiet: Util.mix(Commons.Color.foreground, Commons.Color.background, 0.25)
  // The kit darkens a placeholder, which in a light theme makes it stronger than text.
  readonly property color faint: Util.mix(Commons.Color.foreground, Commons.Color.background, 0.5)

  ListModel { id: times }

  function load(timer) {
    isNew = !timer
    var t = timer || Engine.cleanTimer({ times: [{ seconds: 60 }] })
    timerId = t.id
    nameField.text = isNew ? "" : t.name
    roundsField.text = t.rounds > 0 ? String(t.rounds) : ""
    auto = t.auto
    sound = t.sound
    notify = t.notify
    times.clear()
    for (var i = 0; i < t.times.length; i++) times.append({ name: t.times[i].name, time: Engine.clock(t.times[i].seconds) })
    wrong = null
    original = JSON.stringify(draft())
    form.contentY = 0
    Qt.callLater(function() { nameField.forceActiveFocus() })
  }

  function draft() {
    var list = []
    for (var i = 0; i < times.count; i++) {
      var row = times.get(i)
      list.push({ name: row.name.trim(), seconds: Engine.parseTime(row.time) })
    }
    return { id: timerId, name: nameField.text.trim(), times: list, rounds: Number(roundsField.text) || 0,
      auto: auto, sound: sound, notify: notify }
  }

  function save() {
    var next = draft()
    wrong = null
    if (!next.name) wrong = { where: "name", why: "Give the timer a name." }
    for (var i = 0; i < next.times.length && !wrong; i++)
      if (!next.times[i].seconds) wrong = { where: i, why: "Write the time as 1:30, 90 (seconds) or 5m." }
    if (!wrong) { saved(Engine.cleanTimer(next)); return }
    var field = wrong.where === "name" ? nameField : timeRows.itemAt(wrong.where).timeField
    field.forceActiveFocus()
    field.selectAll() // also when it had the focus already
  }

  function leave() {
    if (JSON.stringify(draft()) === original) back()
    else { discard.selectedIndex = 1; before = Window.activeFocusItem; discard.opened = true; discardKeys.forceActiveFocus() }
  }
  property var before: null

  function addTime() {
    times.append({ name: "", time: "1:00" })
    Qt.callLater(function() { timeRows.itemAt(times.count - 1).nameField.forceActiveFocus() })
  }

  function removeTime(at) {
    times.remove(at)
    Qt.callLater(function() { timeRows.itemAt(Math.min(at, times.count - 1)).timeField.forceActiveFocus() })
  }

  function step(forward) {
    var item = Window.activeFocusItem
    var next = item ? item.nextItemInFocusChain(forward) : null
    if (next) next.forceActiveFocus(forward ? Qt.TabFocusReason : Qt.BacktabFocusReason)
  }

  // The field that has the keyboard: its label takes the accent, since the
  // kit's own focus border is a faint one.
  property var fieldInUse: null

  // Keep the field in use in sight when the window is low.
  function follow() {
    var item = Window.activeFocusItem
    if (!visible || !item) return
    var owner = item
    while (owner && !owner.isField) owner = owner.parent
    fieldInUse = owner
    var at = item.mapToItem(form.contentItem, 0, 0).y
    if (!(at >= 0 && at <= form.contentHeight)) return
    var air = Style.space(24)
    if (at - air < form.contentY) form.contentY = Math.max(0, at - air)
    else if (at + item.height + air > form.contentY + form.height)
      form.contentY = Math.max(0, Math.min(form.contentHeight - form.height, at + item.height + air - form.height))
  }
  Connections {
    target: root.Window.window
    function onActiveFocusItemChanged() { root.follow() }
  }

  Keys.onPressed: function(event) {
    event.accepted = true
    if (event.key === Qt.Key_Escape) leave()
    else if (event.key === Qt.Key_S && (event.modifiers & Qt.ControlModifier)) save()
    else if (event.key === Qt.Key_T && (event.modifiers & Qt.ControlModifier)) addTime()
    else if (event.key === Qt.Key_Down || event.key === Qt.Key_Return || event.key === Qt.Key_Enter) step(true)
    else if (event.key === Qt.Key_Up) step(false)
    else event.accepted = false
  }

  // Coming to a field with the keyboard selects what is in it, so that typing
  // replaces it. An edit takes the message about the old value away.
  component Entry: TextField {
    activeFocusOnTab: true
    placeholderTextColor: root.faint
    onActiveFocusChanged: if (activeFocus && focusReason !== Qt.MouseFocusReason) selectAll()
    onTextEdited: root.wrong = null
  }

  component Problem: Text {
    property var where
    visible: !!root.wrong && root.wrong.where === where
    width: parent.width
    wrapMode: Text.WordWrap
    textFormat: Text.PlainText
    text: root.wrong ? root.wrong.why : ""
    color: Commons.Color.urgent
    font.family: Style.font.family
    font.pixelSize: Style.font.bodySmall
  }

  // A label beside its field, or above it in a narrow window.
  component Field: Grid {
    id: field
    readonly property bool isField: true
    property string label: ""
    property string help: ""
    readonly property real labelWidth: root.narrow ? width : Style.space(150)
    readonly property real fieldWidth: root.narrow ? width : width - labelWidth - columnSpacing
    default property alias content: slot.data

    width: parent ? parent.width : 0
    columns: root.narrow ? 1 : 2
    columnSpacing: Style.space(16)
    rowSpacing: Style.spacing.md

    Text {
      width: field.labelWidth
      topPadding: root.narrow ? 0 : Style.space(7)
      textFormat: Text.PlainText
      text: field.label
      color: root.fieldInUse === field ? Commons.Color.accent : root.quiet
      font.family: Style.font.family
      font.pixelSize: Style.font.body
    }
    Column {
      width: field.fieldWidth
      spacing: Style.spacing.md
      Column { id: slot; width: parent.width; spacing: Style.spacing.md }
      Text {
        visible: text !== ""
        width: parent.width
        wrapMode: Text.WordWrap
        textFormat: Text.PlainText
        text: field.help
        color: root.quiet
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
      }
    }
  }

  PanelSectionHeader {
    id: header
    anchors { left: parent.left; top: parent.top; margins: Style.spacing.panelPadding }
    text: root.isNew ? "New timer" : "Edit timer"
    fontSize: Style.font.body
  }

  Flickable {
    id: form
    anchors {
      left: parent.left; right: parent.right; top: header.bottom; bottom: footer.top
      margins: Style.spacing.panelPadding
      topMargin: Style.spacing.xl
    }
    clip: true
    contentWidth: width
    contentHeight: fields.height
    boundsBehavior: Flickable.StopAtBounds

    Column {
      id: fields
      width: Math.min(form.width, Style.space(640))
      spacing: Style.space(16)

      Field {
        label: "Name"
        Entry {
          id: nameField
          width: parent.width
          maximumLength: 80
        }
        Problem { where: "name" }
      }

      Field {
        label: times.count > 1 ? "Times in a round" : "Time"

        Repeater {
          id: timeRows
          model: times

          delegate: Column {
            id: timeRow
            required property int index
            required property string name
            required property string time
            property alias nameField: label
            property alias timeField: length

            width: parent.width
            spacing: Style.spacing.sm

            Row {
              width: parent.width
              spacing: Style.spacing.controlGap

              Entry {
                id: length
                width: Style.space(96)
                maximumLength: 12
                text: timeRow.time
                onTextEdited: times.setProperty(timeRow.index, "time", text)
                onEditingFinished: {
                  var seconds = Engine.parseTime(text)
                  if (seconds) { text = Engine.clock(seconds); times.setProperty(timeRow.index, "time", text) }
                }
              }
              Entry {
                id: label
                width: parent.width - length.width - parent.spacing - (drop.visible ? drop.width + parent.spacing : 0)
                maximumLength: 40
                placeholderText: "Label, if you want one"
                text: timeRow.name
                onTextEdited: times.setProperty(timeRow.index, "name", text)
              }
              PanelActionButton {
                id: drop
                visible: times.count > 1
                anchors.verticalCenter: parent.verticalCenter
                iconText: "\u{f0156}"
                tooltipText: "Remove this time"
                focusable: true
                hoverColor: Commons.Color.urgent
                onClicked: root.removeTime(timeRow.index)
              }
            }
            Problem { where: timeRow.index }
          }
        }

        Button {
          text: "Add a time"
          iconText: "\u{f0415}"
          bordered: true
          focusable: true
          onClicked: root.addTime()
        }
      }

      Field {
        label: "Rounds"
        Entry {
          id: roundsField
          width: Style.space(96)
          placeholderText: "No end"
          maximumLength: 3
          validator: RegularExpressionValidator { regularExpression: /[0-9]*/ }
        }
      }

      Field {
        label: "The next one starts"
        ButtonGroup {
          value: root.auto ? "auto" : "key"
          options: [{ value: "key", label: "With Space" }, { value: "auto", label: "By itself" }]
          onChanged: function(value) { root.auto = value === "auto" }
        }
      }

      Field {
        label: "Sound at the end"
        ButtonGroup {
          value: root.sound
          options: [{ value: "chime", label: "Chime" }, { value: "bell", label: "Bell" },
            { value: "beeps", label: "Beeps" }, { value: "none", label: "None" }]
          onChanged: function(value) { root.sound = value; root.soundPicked(value) }
        }
      }

      Field {
        label: "Notification"
        help: "When the time ends and the window is not in front."
        ButtonGroup {
          value: root.notify ? "on" : "off"
          options: [{ value: "on", label: "On" }, { value: "off", label: "Off" }]
          onChanged: function(value) { root.notify = value === "on" }
        }
      }
    }
  }

  KeyHints {
    id: footer
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: Style.spacing.panelPadding }
    hints: [
      { key: "Ctrl S", label: "Save", act: function() { root.save() } },
      { key: "↑↓", label: "Field", act: function() { root.step(true) } },
      { key: "←→ Enter", label: "Choose", act: function() {} },
      { key: "Ctrl T", label: "Add a time", act: function() { root.addTime() } },
      { key: "Esc", label: "Cancel", act: function() { root.leave() } }
    ]
  }

  Item {
    id: discardKeys
    Keys.onPressed: function(event) { event.accepted = true; discard.handleKey(event) }
  }

  ConfirmDialog {
    id: discard
    anchors.fill: parent
    message: "Leave without saving your changes?"
    cancelText: "Go back"
    confirmText: "Leave"
    onCanceled: { opened = false; if (root.before) root.before.forceActiveFocus() }
    onConfirmed: { opened = false; root.back() }
  }
}
