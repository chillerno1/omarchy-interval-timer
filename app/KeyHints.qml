import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// The keys that work now, along the bottom of every view. A click does the
// same as the key. hints: [{ key, label, act }]
Flow {
  id: root

  property var hints: []
  property color foreground: Commons.Color.foreground

  spacing: Style.space(16)

  Repeater {
    model: root.hints

    delegate: Item {
      required property var modelData
      implicitWidth: row.width
      implicitHeight: row.height
      opacity: mouse.containsMouse ? 1 : 0.85

      Row {
        id: row
        spacing: Style.space(7)

        BorderSurface {
          width: Math.max(height, keyText.implicitWidth + Style.space(12))
          height: Style.space(22)
          radius: Style.cornerRadius
          color: Util.alpha(root.foreground, mouse.pressed ? Style.pressedFillAlpha : mouse.containsMouse ? Style.hoverFillAlpha : Style.normalFillAlpha)
          borderSpec: Border.flat(Util.alpha(root.foreground, Style.normalBorderAlpha), Style.normalBorderWidth)

          Text {
            id: keyText
            anchors.centerIn: parent
            textFormat: Text.PlainText
            text: modelData.key
            color: root.foreground
            font.family: Style.font.family
            font.pixelSize: Style.font.bodySmall
          }
        }

        Text {
          anchors.verticalCenter: parent.verticalCenter
          textFormat: Text.PlainText
          text: modelData.label
          color: root.foreground
          font.family: Style.font.family
          font.pixelSize: Style.font.body
        }
      }

      MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: modelData.act()
      }
    }
  }
}
