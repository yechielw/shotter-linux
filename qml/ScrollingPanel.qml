import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import "components"

Item {
    Rectangle {
        anchors.fill: parent
        radius: 14
        color: "#f7f8f8"
        border.color: "#35000000"
        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 14
            spacing: 8
            RowLayout {
                Layout.fillWidth: true
                Text { text: "⇊"; color: "#23465e"; font.pixelSize: 24 }
                ColumnLayout {
                    Layout.fillWidth: true; spacing: 1
                    Text { text: "Manual Scrolling Capture"; color: "#28343c"; font.pixelSize: 14; font.weight: Font.DemiBold }
                    Text { text: "Scroll the page, then capture the next viewport"; color: "#788087"; font.pixelSize: 11 }
                }
                ToolButton { text: "×"; implicitWidth: 26; implicitHeight: 26; onClicked: controller.cancelScrollingCapture() }
            }
            RowLayout {
                Layout.fillWidth: true
                Button { text: "Cancel"; onClicked: controller.cancelScrollingCapture() }
                Item { Layout.fillWidth: true }
                Button { text: "Finish"; onClicked: controller.finishScrollingCapture() }
                ShotterButton { text: "Capture Next"; onClicked: controller.scrollAddFrame() }
            }
        }
    }
}
