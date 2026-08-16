import QtQuick
import QtQuick.Controls

Item {
    id: root
    Rectangle {
        anchors.fill: parent
        radius: 10
        color: "#f7f7f7"
        border.color: "#35000000"
        border.width: 1
        Image {
            id: picture
            anchors.fill: parent
            anchors.margins: 6
            anchors.topMargin: 30
            source: pinSource
            fillMode: Image.PreserveAspectFit
            cache: false
        }
        Row {
            anchors.top: parent.top
            anchors.right: parent.right
            anchors.margins: 5
            spacing: 2
            ToolButton {
                text: "✎"
                implicitWidth: 24; implicitHeight: 22
                onClicked: { controller.setEditorVisible(true); controller.openFile() }
                ToolTip.visible: hovered; ToolTip.text: "Edit"
            }
            ToolButton {
                text: "×"
                implicitWidth: 24; implicitHeight: 22
                onClicked: root.Window.window.close()
                ToolTip.visible: hovered; ToolTip.text: "Close"
            }
        }
        MouseArea {
            property point previous
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.top: parent.top
            height: 28
            cursorShape: Qt.SizeAllCursor
            onPressed: mouse => previous = Qt.point(mouse.x, mouse.y)
            onPositionChanged: mouse => {
                if (pressed) controller.movePin(root.Window.window, mouse.x - previous.x, mouse.y - previous.y)
            }
        }
    }
}
