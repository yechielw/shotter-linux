import QtQuick
import QtQuick.Controls

Item {
    id: root
    property url source
    property string tool: "select"
    property color drawColor: "#ff3b30"
    property real thickness: 5
    property bool fillShapes: false
    property bool handDrawn: false
    property real zoom: 1.0
    property var annotations: []
    property var redoStack: []
    property rect selection: Qt.rect(0, 0, 0, 0)
    property point pressPoint: Qt.point(0, 0)
    property var livePoints: []
    property int counter: 1
    property int selectedIndex: -1
    property point textPoint: Qt.point(0, 0)
    property alias imageStatus: baseImage.status
    signal sampledColor(string value)
    signal message(string value)

    width: Math.max(1, baseImage.sourceSize.width * zoom)
    height: Math.max(1, baseImage.sourceSize.height * zoom)
    focus: true

    function normalizedRect(a, b) {
        return Qt.rect(Math.min(a.x, b.x), Math.min(a.y, b.y), Math.abs(b.x - a.x), Math.abs(b.y - a.y))
    }

    function pushAnnotation(annotation) {
        const next = annotations.slice()
        next.push(annotation)
        annotations = next
        redoStack = []
        selectedIndex = next.length - 1
        drawing.requestPaint()
    }

    function undo() {
        if (!annotations.length) return
        const next = annotations.slice()
        const removed = next.pop()
        const redo = redoStack.slice()
        redo.push(removed)
        annotations = next
        redoStack = redo
        selectedIndex = -1
        drawing.requestPaint()
    }

    function redo() {
        if (!redoStack.length) return
        const redo = redoStack.slice()
        const restored = redo.pop()
        const next = annotations.slice()
        next.push(restored)
        annotations = next
        redoStack = redo
        drawing.requestPaint()
    }

    function clearAnnotations() {
        annotations = []
        redoStack = []
        selection = Qt.rect(0, 0, 0, 0)
        selectedIndex = -1
        drawing.requestPaint()
    }

    function cropSelection() {
        if (selection.width < 1 || selection.height < 1) return
        controller.cropCurrent(selection.x * zoom, selection.y * zoom,
                               selection.width * zoom, selection.height * zoom, width, height)
        clearAnnotations()
    }

    function removeSelected() {
        if (selectedIndex >= 0 && selectedIndex < annotations.length) {
            const next = annotations.slice()
            next.splice(selectedIndex, 1)
            annotations = next
            selectedIndex = -1
            drawing.requestPaint()
        } else if (selection.width > 0) {
            controller.erase(selection.x * zoom, selection.y * zoom,
                             selection.width * zoom, selection.height * zoom, width, height)
            selection = Qt.rect(0, 0, 0, 0)
        }
    }

    Image {
        id: baseImage
        anchors.fill: parent
        source: root.source
        fillMode: Image.Stretch
        cache: false
        smooth: root.zoom < 2
    }

    Canvas {
        id: drawing
        anchors.fill: parent
        renderStrategy: Canvas.Cooperative

        function line(ctx, x1, y1, x2, y2) {
            ctx.beginPath(); ctx.moveTo(x1, y1); ctx.lineTo(x2, y2); ctx.stroke()
        }

        function arrow(ctx, a) {
            const dx = a.x2 - a.x1
            const dy = a.y2 - a.y1
            const angle = Math.atan2(dy, dx)
            const head = Math.max(12, a.width * 3.2)
            ctx.beginPath()
            ctx.moveTo(a.x1, a.y1)
            if (a.hand) {
                const cx = (a.x1 + a.x2) / 2 + dy * 0.12
                const cy = (a.y1 + a.y2) / 2 - dx * 0.12
                ctx.quadraticCurveTo(cx, cy, a.x2, a.y2)
            } else ctx.lineTo(a.x2, a.y2)
            ctx.stroke()
            ctx.beginPath()
            ctx.moveTo(a.x2, a.y2)
            ctx.lineTo(a.x2 - head * Math.cos(angle - Math.PI / 6), a.y2 - head * Math.sin(angle - Math.PI / 6))
            ctx.moveTo(a.x2, a.y2)
            ctx.lineTo(a.x2 - head * Math.cos(angle + Math.PI / 6), a.y2 - head * Math.sin(angle + Math.PI / 6))
            ctx.stroke()
        }

        function paintAnnotation(ctx, a, index) {
            ctx.save()
            ctx.strokeStyle = a.color || root.drawColor
            ctx.fillStyle = a.color || root.drawColor
            ctx.lineWidth = a.width || root.thickness
            ctx.lineCap = "round"
            ctx.lineJoin = "round"
            if (a.type === "arrow") arrow(ctx, a)
            else if (a.type === "line") line(ctx, a.x1, a.y1, a.x2, a.y2)
            else if (a.type === "ruler") {
                line(ctx, a.x1, a.y1, a.x2, a.y2)
                const value = Math.round(Math.sqrt(Math.pow(a.x2-a.x1, 2) + Math.pow(a.y2-a.y1, 2))) + " px"
                ctx.font = "600 14px sans-serif"
                const tx = (a.x1+a.x2)/2, ty = (a.y1+a.y2)/2
                ctx.fillRect(tx - ctx.measureText(value).width/2 - 6, ty - 22, ctx.measureText(value).width + 12, 22)
                ctx.fillStyle = "white"; ctx.fillText(value, tx - ctx.measureText(value).width/2, ty - 6)
            } else if (a.type === "rect" || a.type === "highlight") {
                if (a.type === "highlight") ctx.globalAlpha = 0.34
                if (a.fill || a.type === "highlight") ctx.fillRect(a.x, a.y, a.w, a.h)
                else ctx.strokeRect(a.x, a.y, a.w, a.h)
            } else if (a.type === "ellipse") {
                ctx.beginPath(); ctx.ellipse(a.x+a.w/2, a.y+a.h/2, Math.abs(a.w/2), Math.abs(a.h/2), 0, 0, Math.PI*2)
                a.fill ? ctx.fill() : ctx.stroke()
            } else if (a.type === "freehand") {
                if (a.points.length > 0) {
                    ctx.beginPath(); ctx.moveTo(a.points[0].x, a.points[0].y)
                    for (let i=1; i<a.points.length; ++i) ctx.lineTo(a.points[i].x, a.points[i].y)
                    ctx.stroke()
                }
            } else if (a.type === "text") {
                ctx.font = "600 " + Math.max(14, a.width * 4) + "px sans-serif"
                ctx.fillText(a.text, a.x, a.y)
            } else if (a.type === "counter") {
                const radius = Math.max(12, a.width * 3.2)
                ctx.beginPath(); ctx.arc(a.x, a.y, radius, 0, Math.PI*2); ctx.fill()
                ctx.fillStyle = "white"; ctx.font = "700 " + radius + "px sans-serif"
                const label = String(a.value)
                ctx.fillText(label, a.x-ctx.measureText(label).width/2, a.y+radius*0.36)
            } else if (a.type === "spotlight") {
                ctx.globalCompositeOperation = "source-over"
                ctx.fillStyle = "rgba(0,0,0,0.58)"; ctx.fillRect(0, 0, baseImage.sourceSize.width, baseImage.sourceSize.height)
                ctx.globalCompositeOperation = "destination-out"
                ctx.beginPath(); ctx.ellipse(a.x+a.w/2, a.y+a.h/2, Math.abs(a.w/2), Math.abs(a.h/2), 0, 0, Math.PI*2); ctx.fill()
                ctx.globalCompositeOperation = "source-over"
            } else if (a.type === "magnifier") {
                ctx.fillStyle = "rgba(255,255,255,0.18)"
                ctx.beginPath(); ctx.arc(a.x+a.w/2, a.y+a.h/2, Math.max(a.w,a.h)/2, 0, Math.PI*2); ctx.fill(); ctx.stroke()
                ctx.font = "700 16px sans-serif"; ctx.fillText("2×", a.x+a.w/2-10, a.y+a.h/2+6)
            }
            if (index === root.selectedIndex && a.type !== "freehand" && a.type !== "spotlight") {
                ctx.setLineDash([4, 4]); ctx.lineWidth = 1; ctx.strokeStyle = "#147df5"
                const bx = a.x !== undefined ? a.x : Math.min(a.x1,a.x2)
                const by = a.y !== undefined ? a.y : Math.min(a.y1,a.y2)
                const bw = a.w !== undefined ? a.w : Math.abs(a.x2-a.x1)
                const bh = a.h !== undefined ? a.h : Math.abs(a.y2-a.y1)
                ctx.strokeRect(bx-5, by-5, Math.max(10,bw+10), Math.max(10,bh+10))
            }
            ctx.restore()
        }

        onPaint: {
            const ctx = getContext("2d")
            ctx.reset()
            ctx.scale(root.zoom, root.zoom)
            for (let i=0; i<root.annotations.length; ++i) paintAnnotation(ctx, root.annotations[i], i)
            if (root.livePoints.length > 1) paintAnnotation(ctx, {type:"freehand", points:root.livePoints, color:root.drawColor, width:root.thickness}, -1)
        }
    }

    Rectangle {
        id: marquee
        visible: root.selection.width > 0 && root.selection.height > 0
        x: root.selection.x * root.zoom
        y: root.selection.y * root.zoom
        width: root.selection.width * root.zoom
        height: root.selection.height * root.zoom
        color: "transparent"
        border.color: "white"
        border.width: 1
        Rectangle { anchors.fill: parent; anchors.margins: -1; color: "transparent"; border.color: "#66000000"; border.width: 1 }
        Repeater {
            model: [Qt.point(0,0), Qt.point(1,0), Qt.point(0,1), Qt.point(1,1)]
            Rectangle {
                required property point modelData
                x: modelData.x * marquee.width - 4
                y: modelData.y * marquee.height - 4
                width: 8; height: 8; radius: 2
                color: "white"; border.color: "#777"
            }
        }
        Rectangle {
            anchors.horizontalCenter: parent.horizontalCenter
            anchors.top: parent.top
            anchors.topMargin: -32
            width: selectionLabel.implicitWidth + 18; height: 25; radius: 6
            color: "#d934383b"
            Text {
                id: selectionLabel
                anchors.centerIn: parent; color: "white"; font.pixelSize: 12
                text: Math.round(root.selection.width) + " × " + Math.round(root.selection.height)
            }
        }
    }

    TextField {
        id: textEditor
        visible: false
        x: root.textPoint.x * root.zoom
        y: root.textPoint.y * root.zoom - height
        width: Math.max(180, contentWidth + 24)
        placeholderText: "Type a label…"
        color: root.drawColor
        font.pixelSize: Math.max(16, root.thickness * 4) * root.zoom
        background: Rectangle { radius: 5; color: "#eaffffff"; border.color: root.drawColor }
        function commit() {
            if (text.length) root.pushAnnotation({type:"text", x:root.textPoint.x, y:root.textPoint.y, text:text, color:root.drawColor, width:root.thickness})
            text = ""; visible = false; root.forceActiveFocus()
        }
        onAccepted: commit()
        Keys.onEscapePressed: { text = ""; visible = false; root.forceActiveFocus() }
    }

    MouseArea {
        id: interaction
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: root.tool === "select" ? Qt.CrossCursor : root.tool === "color" ? Qt.PointingHandCursor : Qt.CrossCursor
        onPressed: mouse => {
            root.forceActiveFocus()
            const p = Qt.point(mouse.x / root.zoom, mouse.y / root.zoom)
            root.pressPoint = p
            if (root.tool === "freehand") root.livePoints = [p]
            else if (root.tool === "counter") {
                root.pushAnnotation({type:"counter", x:p.x, y:p.y, value:root.counter++, color:root.drawColor, width:root.thickness})
            } else if (root.tool === "text") {
                root.textPoint = p; textEditor.visible = true; textEditor.forceActiveFocus()
            } else if (root.tool === "color") {
                const value = controller.pixelColor(mouse.x, mouse.y, root.width, root.height)
                root.drawColor = value; root.sampledColor(value); root.message(value + " copied")
            } else root.selection = Qt.rect(p.x, p.y, 0, 0)
        }
        onPositionChanged: mouse => {
            const p = Qt.point(mouse.x / root.zoom, mouse.y / root.zoom)
            if (pressed) {
                if (root.tool === "freehand") {
                    const points = root.livePoints.slice(); points.push(p); root.livePoints = points; drawing.requestPaint()
                } else if (root.tool !== "counter" && root.tool !== "text" && root.tool !== "color") {
                    let end = p
                    if (mouse.modifiers & Qt.ShiftModifier) {
                        const side = Math.max(Math.abs(p.x-root.pressPoint.x), Math.abs(p.y-root.pressPoint.y))
                        end = Qt.point(root.pressPoint.x + (p.x<root.pressPoint.x?-side:side), root.pressPoint.y + (p.y<root.pressPoint.y?-side:side))
                    }
                    root.selection = root.normalizedRect(root.pressPoint, end)
                }
            } else if (root.tool === "color") root.sampledColor(controller.pixelColor(mouse.x, mouse.y, root.width, root.height))
        }
        onReleased: mouse => {
            const p = Qt.point(mouse.x / root.zoom, mouse.y / root.zoom)
            if (root.tool === "freehand") {
                if (root.livePoints.length) root.pushAnnotation({type:"freehand", points:root.livePoints.slice(), color:root.drawColor, width:root.thickness})
                root.livePoints = []
            } else if (root.tool === "pixelate" && root.selection.width > 1) {
                controller.pixelate(root.selection.x*root.zoom, root.selection.y*root.zoom, root.selection.width*root.zoom, root.selection.height*root.zoom, root.width, root.height, Math.round(root.thickness*2+4)); root.selection=Qt.rect(0,0,0,0)
            } else if (root.tool === "erase" && root.selection.width > 1) {
                controller.erase(root.selection.x*root.zoom, root.selection.y*root.zoom, root.selection.width*root.zoom, root.selection.height*root.zoom, root.width, root.height); root.selection=Qt.rect(0,0,0,0)
            } else if (["rect","ellipse","highlight","spotlight","magnifier"].indexOf(root.tool) >= 0 && root.selection.width > 1) {
                root.pushAnnotation({type:root.tool, x:root.selection.x, y:root.selection.y, w:root.selection.width, h:root.selection.height, color:root.drawColor, width:root.thickness, fill:root.fillShapes}); root.selection=Qt.rect(0,0,0,0)
            } else if (["arrow","line","ruler"].indexOf(root.tool) >= 0 && (Math.abs(p.x-root.pressPoint.x)>1 || Math.abs(p.y-root.pressPoint.y)>1)) {
                root.pushAnnotation({type:root.tool, x1:root.pressPoint.x, y1:root.pressPoint.y, x2:p.x, y2:p.y, color:root.drawColor, width:root.thickness, hand:root.handDrawn}); root.selection=Qt.rect(0,0,0,0)
            }
            drawing.requestPaint()
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) { if (root.tool === "select") root.cropSelection(); event.accepted = true }
        else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) { root.removeSelected(); event.accepted = true }
        else if (event.key === Qt.Key_Escape) { root.selection=Qt.rect(0,0,0,0); root.selectedIndex=-1; drawing.requestPaint(); event.accepted=true }
        else if (event.key === Qt.Key_Z && (event.modifiers & Qt.ControlModifier)) { (event.modifiers & Qt.ShiftModifier) ? root.redo() : root.undo(); event.accepted=true }
        else if (event.key === Qt.Key_B) { root.tool="pixelate"; event.accepted=true }
        else if (event.key === Qt.Key_V) { root.tool="select"; event.accepted=true }
        else if (event.key === Qt.Key_Tab) {
            const value=controller.pixelColor(interaction.mouseX,interaction.mouseY,root.width,root.height); root.drawColor=value; root.sampledColor(value); event.accepted=true
        }
    }
}
