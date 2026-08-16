import QtQuick
import QtQuick.Controls

MenuItem {
    id: control
    implicitHeight: 30
    leftPadding: 10
    rightPadding: 10
    font.pixelSize: 13

    contentItem: Text {
        text: control.text
        font: control.font
        color: control.enabled ? "#282828" : "#9b9b9b"
        horizontalAlignment: Text.AlignLeft
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        radius: 5
        color: control.highlighted ? "#e9e9e8" : "transparent"
    }
}
