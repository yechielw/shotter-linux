import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

MenuItem {
    id: control
    implicitHeight: 30
    leftPadding: 10
    rightPadding: 10
    font.pixelSize: 13

    contentItem: RowLayout {
        spacing: 18
        Text {
            Layout.fillWidth: true
            text: control.text.split("\t")[0]
            font: control.font
            color: control.enabled ? "#282828" : "#9b9b9b"
            elide: Text.ElideRight
        }
        Text {
            text: control.text.split("\t")[1] || ""
            font: control.font
            color: "#8b8b8b"
        }
    }

    background: Rectangle {
        radius: 5
        color: control.highlighted ? "#e9e9e8" : "transparent"
    }
}
