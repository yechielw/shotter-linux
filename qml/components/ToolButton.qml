import QtQuick
import QtQuick.Controls

ToolButton {
    id: control
    property string toolTip: ""
    property string iconName: ""
    property bool selected: false
    property real iconSize: 20
    property color iconColor: "#4d5155"
    implicitWidth: 30
    implicitHeight: 30
    hoverEnabled: true
    font.pixelSize: 17
    scale: down ? 0.94 : 1
    Behavior on scale { NumberAnimation { duration: 90; easing.type: Easing.OutCubic } }
    background: Rectangle {
        radius: 6
        color: control.selected ? "#e4e4e3" : control.down ? "#dededd" : control.hovered ? "#eeeeed" : "transparent"
        border.color: control.selected ? "#18000000" : "transparent"
        border.width: 1
        Behavior on color { ColorAnimation { duration: 110 } }
    }
    contentItem: Item {
        ToolbarIcon {
            anchors.centerIn: parent
            visible: control.iconName.length > 0
            name: control.iconName
            iconSize: control.iconSize
            iconColor: control.enabled ? (control.selected ? "#20282d" : control.iconColor) : "#a4a8ab"
        }
        Text {
            anchors.fill: parent
            visible: control.iconName.length === 0
            text: control.text
            color: control.enabled ? (control.selected ? "#20282d" : control.iconColor) : "#a4a8ab"
            font: control.font
            horizontalAlignment: Text.AlignHCenter
            verticalAlignment: Text.AlignVCenter
        }
    }
    ToolTip.visible: hovered && toolTip.length > 0
    ToolTip.text: toolTip
    ToolTip.delay: 450
}
