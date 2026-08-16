import QtQuick
import QtQuick.Controls

Button {
    id: control
    property color accent: "#147df5"
    property bool compact: false
    implicitHeight: compact ? 30 : 36
    implicitWidth: compact ? 34 : Math.max(88, contentItem.implicitWidth + 26)
    hoverEnabled: true
    font.pixelSize: 13
    background: Rectangle {
        radius: 8
        color: control.down ? Qt.darker(control.accent, 1.12) : control.hovered ? Qt.lighter(control.accent, 1.08) : control.accent
        opacity: control.enabled ? 1 : 0.42
    }
    contentItem: Text {
        text: control.text
        color: "white"
        font: control.font
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }
}
