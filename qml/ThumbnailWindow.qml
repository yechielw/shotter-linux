import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"

Window {
    id: root
    objectName: "shotterThumbnail"
    property url source
    width: 258
    height: 210
    flags: Qt.Tool | Qt.FramelessWindowHint | Qt.WindowStaysOnTopHint
    color: "transparent"
    Rectangle {
        anchors.fill: parent
        radius: 15
        color: "#fbfbfa"
        border.color: "#38000000"
        ToolbarIcon {
            anchors.top: parent.top
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.topMargin: 3
            name: "preview-grip"
        }
        Image {
            anchors { left: parent.left; right: parent.right; top: parent.top; margins: 9 }
            anchors.topMargin: 14
            height: 158
            source: root.source
            fillMode: Image.PreserveAspectFit
        }
        RowLayout {
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom; bottomMargin: 6 }
            spacing: 4
            ToolButton { iconName:"edit"; toolTip:"Edit"; onClicked:{ controller.reopenEditor(); root.hide() } }
            ToolButton { iconName:"copy"; toolTip:"Copy"; onClicked:{ controller.copyCurrent(); root.hide() } }
            ToolButton { iconName:"save"; toolTip:"Save"; onClicked:{ controller.saveCurrent(); root.hide() } }
            ToolButton {
                iconName:"ocr"; toolTip:"Extract Text or QR Code"; onClicked:recognitionMenu.open()
                ShotterMenu {
                    id: recognitionMenu
                    ShotterMenuItem { text:"Extract Text"; onTriggered:controller.recognizeText() }
                    ShotterMenuItem { text:"Extract QR Code"; onTriggered:controller.recognizeQr() }
                }
            }
            ToolButton { iconName:"pin"; toolTip:"Pin"; onClicked:{ controller.pinCurrent(); root.hide() } }
        }
    }
}
