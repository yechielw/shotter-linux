import QtQuick
import QtQuick.Controls

ToolButton {
    id: control
    property string toolTip: ""
    property bool selected: false
    property color iconColor: "#4d5155"
    implicitWidth: 38
    implicitHeight: 38
    hoverEnabled: true
    font.pixelSize: 19
    background: Rectangle {
        radius: 8
        color: control.selected ? "#e7e7e7" : control.down ? "#e2e5e7" : control.hovered ? "#f0f1f2" : "transparent"
    }
    contentItem: Text {
        text: control.text
        color: control.enabled ? control.iconColor : "#a4a8ab"
        font: control.font
        horizontalAlignment: Text.AlignHCenter
        verticalAlignment: Text.AlignVCenter
    }
    ToolTip.visible: hovered && toolTip.length > 0
    ToolTip.text: toolTip
    ToolTip.delay: 450
}
