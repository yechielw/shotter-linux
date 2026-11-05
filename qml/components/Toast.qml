import QtQuick

Rectangle {
    id: root
    property string message: ""
    visible: opacity > 0.01 && message.length > 0
    opacity: 0
    radius: 9
    color: "#dc383c40"
    implicitWidth: Math.min(label.implicitWidth + 30, parent ? parent.width - 24 : 600)
    implicitHeight: 36
    onMessageChanged: {
        if (message.length) {
            opacity = 1
            timer.restart()
        }
    }
    Behavior on opacity { NumberAnimation { duration: 180 } }
    Text {
        id: label
        anchors.centerIn: parent
        width: parent.width - 30
        elide: Text.ElideRight
        horizontalAlignment: Text.AlignHCenter
        text: root.message
        color: "white"
        font.pixelSize: 13
    }
    Timer {
        id: timer
        interval: 2200
        onTriggered: root.opacity = 0
    }
}
