import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"

Window {
    id: root
    property url source
    width: 230
    height: 190
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "transparent"
    Rectangle {
        anchors.fill: parent
        radius: 12
        color: "#f4f5f5"
        border.color: "#33000000"
        Image {
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 10 }
            height: 132
            source: root.source
            fillMode: Image.PreserveAspectFit
        }
        RowLayout {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom; margins: 8 }
            spacing: 2
            ToolButton { text: "✎"; toolTip: "Edit"; onClicked: { controller.setEditorVisible(true); root.hide() } }
            ToolButton { text: "▣"; toolTip: "Copy"; onClicked: controller.copyCurrent() }
            ToolButton { text: "▤"; toolTip: "Save"; onClicked: controller.saveCurrent() }
            ToolButton { text: "⌁"; toolTip: "OCR / QR"; onClicked: controller.recognizeText() }
            ToolButton { text: "⌖"; toolTip: "Pin"; onClicked: controller.pinCurrent() }
        }
    }
}
