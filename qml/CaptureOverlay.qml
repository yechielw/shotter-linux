import QtQuick

Item {
    id: root
    focus: true
    property point origin: Qt.point(0, 0)
    property rect globalSelection: Qt.rect(0, 0, 0, 0)
    property rect selection: Qt.rect(globalSelection.x - captureScreenX,
                                     globalSelection.y - captureScreenY,
                                     globalSelection.width, globalSelection.height)
    property bool captureDragging: false
    onGlobalSelectionChanged: shade.requestPaint()

    Image {
        anchors.fill: parent
        source: captureSource
        fillMode: Image.Stretch
        cache: false
    }

    Canvas {
        id: shade
        anchors.fill: parent
        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.fillStyle = "rgba(5, 16, 24, 0.48)"
            ctx.fillRect(0, 0, width, height)
            if (root.selection.width > 1 && root.selection.height > 1) {
                ctx.clearRect(root.selection.x, root.selection.y, root.selection.width, root.selection.height)
                ctx.strokeStyle = "rgba(255,255,255,0.94)"
                ctx.lineWidth = 1
                ctx.strokeRect(root.selection.x + 0.5, root.selection.y + 0.5, root.selection.width - 1, root.selection.height - 1)
            }
        }
    }

    Rectangle {
        visible: root.captureDragging && root.selection.width > 1 && root.selection.height > 1
        x: Math.max(10, Math.min(root.selection.x + root.selection.width / 2 - width / 2, root.width - width - 10))
        y: Math.max(10, root.selection.y - height - 10)
        width: dimensions.implicitWidth + 20
        height: 30
        radius: 7
        color: "#e934383b"
        Text {
            id: dimensions
            anchors.centerIn: parent
            color: "white"
            font.pixelSize: 13
            text: Math.round(root.selection.width) + " × " + Math.round(root.selection.height)
        }
    }

    Rectangle {
        visible: !root.captureDragging
        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 32
        width: hint.implicitWidth + 28
        height: 36
        radius: 9
        color: "#d934383b"
        Text {
            id: hint
            anchors.centerIn: parent
            text: "Drag to capture  •  Shift for square  •  Esc to cancel"
            color: "white"
            font.pixelSize: 13
        }
    }

    MouseArea {
        anchors.fill: parent
        cursorShape: Qt.CrossCursor
        onPressed: mouse => {
            root.origin = Qt.point(captureScreenX + mouse.x, captureScreenY + mouse.y)
            root.captureDragging = true
            controller.previewArea(captureScreenName, mouse.x, mouse.y, 0, 0)
        }
        onPositionChanged: mouse => {
            if (!root.captureDragging) return
            const currentX = captureScreenX + mouse.x
            const currentY = captureScreenY + mouse.y
            let dx = currentX - root.origin.x
            let dy = currentY - root.origin.y
            if (mouse.modifiers & Qt.ShiftModifier) {
                const side = Math.max(Math.abs(dx), Math.abs(dy))
                dx = (dx < 0 ? -1 : 1) * side
                dy = (dy < 0 ? -1 : 1) * side
            }
            controller.previewArea(captureScreenName,
                                   Math.min(root.origin.x, root.origin.x + dx) - captureScreenX,
                                   Math.min(root.origin.y, root.origin.y + dy) - captureScreenY,
                                   Math.abs(dx), Math.abs(dy))
        }
        onReleased: {
            root.captureDragging = false
            if (root.selection.width > 3 && root.selection.height > 3)
                controller.completeArea(captureScreenName, root.selection.x, root.selection.y,
                                        root.selection.width, root.selection.height, root.width, root.height)
            else
                controller.cancelArea()
        }
    }

    Keys.onEscapePressed: controller.cancelArea()
}
