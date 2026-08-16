import QtQuick
import QtQuick.Controls
import "components"

Item {
    id: root
    HoverHandler { id: hover }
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
            opacity: hover.hovered ? 1 : 0
            Behavior on opacity { NumberAnimation { duration:120 } }
            ToolButton {
                iconName: "edit"
                implicitWidth: 24; implicitHeight: 22
                toolTip: "Edit"
                onClicked: controller.openPath(pinPath)
            }
            ToolButton {
                iconName: "close"
                implicitWidth: 24; implicitHeight: 22
                onClicked: root.Window.window.close()
                toolTip: "Close"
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
            onWheel: wheel => controller.resizePin(root.Window.window, wheel.angleDelta.y > 0 ? 1.08 : 1/1.08)
        }
    }
}
