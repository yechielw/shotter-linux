import QtQuick
import QtQuick.Controls

Item {
    id: root
    property url source
    property string tool: "select"
    property color drawColor: "#ff0c01"
    property real thickness: 5
    property bool fillShapes: false
    property real fillOpacity: 1
    property bool handDrawn: false
    property real zoom: 1.0
    property var annotations: []
    property var redoStack: []
    property rect selection: Qt.rect(0, 0, 0, 0)
    property point pressPoint: Qt.point(0, 0)
    property var livePoints: []
    property int counter: 1
    property int selectedIndex: -1
    readonly property var selectedAnnotation: selectedIndex >= 0 && selectedIndex < annotations.length ? annotations[selectedIndex] : null
    property point textPoint: Qt.point(0, 0)
    property string dragMode: ""
    property var dragStartAnnotation: null
    property rect dragStartSelection: Qt.rect(0, 0, 0, 0)
    property string counterInput: ""
    property bool panning: false
    property bool spaceHeld: false
    property point lastPointer: Qt.point(0,0)
    property alias imageStatus: baseImage.status
    signal sampledColor(string value)
    signal message(string value)
    signal toolRequested(string value)
    signal panRequested(real dx, real dy)
    signal zoomRequested(real factor)

    width: Math.max(1, baseImage.sourceSize.width * zoom)
    height: Math.max(1, baseImage.sourceSize.height * zoom)
    focus: true

    function normalizedRect(a, b) {
        return Qt.rect(Math.min(a.x, b.x), Math.min(a.y, b.y), Math.abs(b.x - a.x), Math.abs(b.y - a.y))
    }

    function cloneAnnotation(annotation) {
        const copy = {}
        for (const key in annotation) copy[key] = annotation[key]
        return copy
    }

    function annotationBounds(annotation) {
        if (annotation.type === "counter") {
            const radius = Math.max(12, annotation.width * 3.2)
            return Qt.rect(annotation.x-radius, annotation.y-radius, radius*2, radius*2)
        }
        if (annotation.type === "text")
            return Qt.rect(annotation.x, annotation.y-Math.max(16,annotation.width*4),
                           Math.max(60,annotation.text.length*Math.max(9,annotation.width*2.2)), Math.max(20,annotation.width*5))
        if (annotation.x !== undefined)
            return Qt.rect(annotation.x, annotation.y, annotation.w || 1, annotation.h || 1)
        if (annotation.points !== undefined && annotation.points.length) {
            let minX=annotation.points[0].x, maxX=minX, minY=annotation.points[0].y, maxY=minY
            for (let i=1; i<annotation.points.length; ++i) {
                minX=Math.min(minX,annotation.points[i].x); maxX=Math.max(maxX,annotation.points[i].x)
                minY=Math.min(minY,annotation.points[i].y); maxY=Math.max(maxY,annotation.points[i].y)
            }
            return Qt.rect(minX,minY,Math.max(1,maxX-minX),Math.max(1,maxY-minY))
        }
        return Qt.rect(Math.min(annotation.x1,annotation.x2), Math.min(annotation.y1,annotation.y2),
                       Math.max(1,Math.abs(annotation.x2-annotation.x1)), Math.max(1,Math.abs(annotation.y2-annotation.y1)))
    }

    function annotationAt(point) {
        const tolerance = 8 / Math.max(0.25, zoom)
        for (let i=annotations.length-1; i>=0; --i) {
            const bounds = annotationBounds(annotations[i])
            if (point.x >= bounds.x-tolerance && point.x <= bounds.x+bounds.width+tolerance
                    && point.y >= bounds.y-tolerance && point.y <= bounds.y+bounds.height+tolerance)
                return i
        }
        return -1
    }

    function moveAnnotation(annotation, dx, dy) {
        const moved = cloneAnnotation(annotation)
        if (moved.points !== undefined)
            moved.points = moved.points.map(point => Qt.point(point.x+dx,point.y+dy))
        else if (moved.x !== undefined) { moved.x += dx; moved.y += dy }
        else { moved.x1 += dx; moved.y1 += dy; moved.x2 += dx; moved.y2 += dy }
        return moved
    }

    function updateSelected(values) {
        if (selectedIndex < 0 || selectedIndex >= annotations.length) return
        const next = annotations.slice()
        const updated = cloneAnnotation(next[selectedIndex])
        for (const key in values) updated[key] = values[key]
        next[selectedIndex] = updated
        annotations = next
        drawing.requestPaint()
    }

    function copySelection() {
        if (selection.width < 1 || selection.height < 1) return
        controller.exportRegion(root, selection.x*zoom, selection.y*zoom,
                                selection.width*zoom, selection.height*zoom, "copy")
    }

    function adjustSelection(dx, dy, resize) {
        if (selection.width < 1 || selection.height < 1) return
        if (resize)
            selection = Qt.rect(selection.x, selection.y, Math.max(1,selection.width+dx), Math.max(1,selection.height+dy))
        else
            selection = Qt.rect(selection.x+dx, selection.y+dy, selection.width, selection.height)
    }

    function expandSelection(amount) {
        if (selection.width < 1 || selection.height < 1) return
        selection = Qt.rect(selection.x-amount, selection.y-amount,
                            Math.max(1,selection.width+amount*2), Math.max(1,selection.height+amount*2))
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

    function copyHoveredColor() {
        const value = controller.copyPixelColor(interaction.mouseX, interaction.mouseY, width, height)
        drawColor = value
        sampledColor(value)
        message(value + " copied")
    }

    function copyDarkestHoveredColor() {
        const value=controller.copyDarkestColor(interaction.mouseX,interaction.mouseY,width,height)
        drawColor=value; sampledColor(value); message("Text color " + value + " copied")
    }

    function copyAverageSelectionColor() {
        if (selection.width < 1 || selection.height < 1) return
        const value=controller.copyAverageColor(selection.x*zoom,selection.y*zoom,
                                                selection.width*zoom,selection.height*zoom,width,height)
        drawColor=value; sampledColor(value); message("Average color " + value + " copied")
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
        onImageLoaded: requestPaint()
        Component.onCompleted: { if (root.source.toString().length) loadImage(root.source) }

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
                if (a.fill || a.type === "highlight") {
                    ctx.save(); ctx.globalAlpha = a.type === "highlight" ? 0.35 : (a.fillOpacity === undefined ? 1 : a.fillOpacity)
                    ctx.fillRect(a.x, a.y, a.w, a.h); ctx.restore()
                }
                else ctx.strokeRect(a.x, a.y, a.w, a.h)
            } else if (a.type === "ellipse") {
                ctx.beginPath(); ctx.ellipse(a.x+a.w/2, a.y+a.h/2, Math.abs(a.w/2), Math.abs(a.h/2), 0, 0, Math.PI*2)
                if (a.fill) {
                    ctx.save(); ctx.globalAlpha = a.fillOpacity === undefined ? 1 : a.fillOpacity; ctx.fill(); ctx.restore()
                } else ctx.stroke()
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
                ctx.fillStyle = "rgba(0,0,0," + (a.darkness || 0.58) + ")"; ctx.fillRect(0, 0, baseImage.sourceSize.width, baseImage.sourceSize.height)
                ctx.globalCompositeOperation = "destination-out"
                ctx.beginPath(); ctx.ellipse(a.x+a.w/2, a.y+a.h/2, Math.abs(a.w/2), Math.abs(a.h/2), 0, 0, Math.PI*2); ctx.fill()
                ctx.globalCompositeOperation = "source-over"
            } else if (a.type === "magnifier") {
                const diameter = Math.max(a.w,a.h)
                const radius = diameter/2
                const cx = a.x+a.w/2, cy = a.y+a.h/2
                ctx.save()
                ctx.beginPath(); ctx.arc(cx,cy,radius,0,Math.PI*2); ctx.clip()
                if (drawing.isImageLoaded(root.source))
                    ctx.drawImage(root.source, cx-diameter/4, cy-diameter/4, diameter/2, diameter/2,
                                  cx-radius, cy-radius, diameter, diameter)
                else { ctx.fillStyle="rgba(255,255,255,0.3)"; ctx.fill() }
                ctx.restore()
                ctx.lineWidth = Math.max(2,a.width); ctx.strokeStyle = a.color || root.drawColor
                ctx.beginPath(); ctx.arc(cx,cy,radius-ctx.lineWidth/2,0,Math.PI*2); ctx.stroke()
            }
            if (index === root.selectedIndex) {
                const bounds = root.annotationBounds(a)
                const pad=5/root.zoom, handle=3.5/root.zoom
                const bx=bounds.x-pad, by=bounds.y-pad, bw=Math.max(pad*2,bounds.width+pad*2), bh=Math.max(pad*2,bounds.height+pad*2)
                ctx.setLineDash([4/root.zoom,4/root.zoom]); ctx.lineWidth=1/root.zoom; ctx.strokeStyle="#147df5"
                ctx.strokeRect(bx,by,bw,bh)
                ctx.setLineDash([]); ctx.fillStyle="white"
                const handles=[[bx,by],[bx+bw,by],[bx,by+bh],[bx+bw,by+bh]]
                for (let h=0; h<handles.length; ++h) {
                    ctx.beginPath(); ctx.arc(handles[h][0],handles[h][1],handle,0,Math.PI*2); ctx.fill(); ctx.stroke()
                }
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

    onSourceChanged: {
        if (source.toString().length) drawing.loadImage(source)
    }

    Rectangle {
        id: marquee
        z: 4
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
                property rect startSelection: Qt.rect(0,0,0,0)
                x: modelData.x * marquee.width - 4
                y: modelData.y * marquee.height - 4
                width: 8; height: 8; radius: 2
                color: "white"; border.color: "#777"
                MouseArea {
                    anchors.fill: parent
                    anchors.margins: -6
                    cursorShape: parent.modelData.x === parent.modelData.y ? Qt.SizeFDiagCursor : Qt.SizeBDiagCursor
                    onPressed: parent.startSelection = root.selection
                    onPositionChanged: mouse => {
                        if (!pressed) return
                        const displayPoint = mapToItem(root, mouse.x, mouse.y)
                        const point = Qt.point(displayPoint.x/root.zoom,displayPoint.y/root.zoom)
                        const opposite = Qt.point(parent.modelData.x ? parent.startSelection.x : parent.startSelection.x+parent.startSelection.width,
                                                   parent.modelData.y ? parent.startSelection.y : parent.startSelection.y+parent.startSelection.height)
                        root.selection = root.normalizedRect(opposite,point)
                    }
                }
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

    Timer {
        id: counterInputTimer
        interval: 900
        onTriggered: root.counterInput = ""
    }

    MouseArea {
        id: interaction
        z: 2
        anchors.fill: parent
        hoverEnabled: true
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: root.tool === "select" ? Qt.CrossCursor : root.tool === "color" ? Qt.PointingHandCursor : Qt.CrossCursor
        onPressed: mouse => {
            root.forceActiveFocus()
            if (mouse.button === Qt.RightButton || root.spaceHeld) {
                root.panning=true; root.lastPointer=Qt.point(mouse.x,mouse.y); return
            }
            const p = Qt.point(mouse.x / root.zoom, mouse.y / root.zoom)
            root.pressPoint = p
            if (root.tool === "select") {
                const hit = root.annotationAt(p)
                if (hit >= 0) {
                    root.selectedIndex = hit
                    root.dragMode = "annotation"
                    root.dragStartAnnotation = root.cloneAnnotation(root.annotations[hit])
                    root.selection = Qt.rect(0,0,0,0)
                    drawing.requestPaint()
                } else if (p.x >= root.selection.x && p.x <= root.selection.x+root.selection.width
                           && p.y >= root.selection.y && p.y <= root.selection.y+root.selection.height) {
                    root.dragMode = "selectionMove"
                    root.dragStartSelection = root.selection
                } else {
                    root.selectedIndex = -1
                    root.dragMode = "selectionCreate"
                    root.selection = Qt.rect(p.x,p.y,0,0)
                    drawing.requestPaint()
                }
            } else if (root.tool === "freehand") root.livePoints = [p]
            else if (root.tool === "counter") {
                root.pushAnnotation({type:"counter", x:p.x, y:p.y, value:root.counter++, color:root.drawColor, width:root.thickness})
            } else if (root.tool === "text") {
                root.textPoint = p; textEditor.visible = true; textEditor.forceActiveFocus()
            } else if (root.tool === "color") {
                const value = controller.copyPixelColor(mouse.x, mouse.y, root.width, root.height)
                root.drawColor = value; root.sampledColor(value); root.message(value + " copied")
            } else root.selection = Qt.rect(p.x, p.y, 0, 0)
        }
        onPositionChanged: mouse => {
            if (root.panning) {
                root.panRequested(mouse.x-root.lastPointer.x,mouse.y-root.lastPointer.y)
                root.lastPointer=Qt.point(mouse.x,mouse.y)
                return
            }
            const p = Qt.point(mouse.x / root.zoom, mouse.y / root.zoom)
            if (pressed) {
                if (root.tool === "select" && root.dragMode === "annotation" && root.selectedIndex >= 0) {
                    const next = root.annotations.slice()
                    next[root.selectedIndex] = root.moveAnnotation(root.dragStartAnnotation,
                                                                   p.x-root.pressPoint.x, p.y-root.pressPoint.y)
                    root.annotations = next
                    drawing.requestPaint()
                } else if (root.tool === "select" && root.dragMode === "selectionMove") {
                    root.selection = Qt.rect(root.dragStartSelection.x+p.x-root.pressPoint.x,
                                             root.dragStartSelection.y+p.y-root.pressPoint.y,
                                             root.dragStartSelection.width,root.dragStartSelection.height)
                } else if (root.tool === "select" && root.dragMode === "selectionCreate") {
                    let end = p
                    if (mouse.modifiers & Qt.ShiftModifier) {
                        const side = Math.max(Math.abs(p.x-root.pressPoint.x), Math.abs(p.y-root.pressPoint.y))
                        end = Qt.point(root.pressPoint.x+(p.x<root.pressPoint.x?-side:side),
                                       root.pressPoint.y+(p.y<root.pressPoint.y?-side:side))
                    }
                    root.selection = root.normalizedRect(root.pressPoint,end)
                } else if (root.tool === "freehand") {
                    const points = root.livePoints.slice(); points.push(p); root.livePoints = points; drawing.requestPaint()
                } else if (root.tool !== "select" && root.tool !== "counter" && root.tool !== "text" && root.tool !== "color") {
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
            if (root.panning) { root.panning=false; return }
            const p = Qt.point(mouse.x / root.zoom, mouse.y / root.zoom)
            if (root.tool === "select") {
                root.dragMode = ""
                root.dragStartAnnotation = null
            } else if (root.tool === "freehand") {
                if (root.livePoints.length) root.pushAnnotation({type:"freehand", points:root.livePoints.slice(), color:root.drawColor, width:root.thickness})
                root.livePoints = []
            } else if (root.tool === "pixelate" && root.selection.width > 1) {
                controller.pixelate(root.selection.x*root.zoom, root.selection.y*root.zoom, root.selection.width*root.zoom, root.selection.height*root.zoom, root.width, root.height, Math.round(root.thickness*2+4)); root.selection=Qt.rect(0,0,0,0)
            } else if (root.tool === "erase" && root.selection.width > 1) {
                controller.erase(root.selection.x*root.zoom, root.selection.y*root.zoom, root.selection.width*root.zoom, root.selection.height*root.zoom, root.width, root.height); root.selection=Qt.rect(0,0,0,0)
            } else if (["rect","ellipse","highlight","spotlight","magnifier"].indexOf(root.tool) >= 0 && root.selection.width > 1) {
                root.pushAnnotation({type:root.tool, x:root.selection.x, y:root.selection.y, w:root.selection.width, h:root.selection.height, color:root.drawColor, width:root.thickness, fill:root.fillShapes, fillOpacity:root.fillOpacity, hand:root.handDrawn}); root.selection=Qt.rect(0,0,0,0)
            } else if (["arrow","line","ruler"].indexOf(root.tool) >= 0 && (Math.abs(p.x-root.pressPoint.x)>1 || Math.abs(p.y-root.pressPoint.y)>1)) {
                root.pushAnnotation({type:root.tool, x1:root.pressPoint.x, y1:root.pressPoint.y, x2:p.x, y2:p.y, color:root.drawColor, width:root.thickness, hand:root.handDrawn}); root.selection=Qt.rect(0,0,0,0)
            }
            drawing.requestPaint()
        }
        onWheel: wheel => {
            root.zoomRequested(wheel.angleDelta.y >= 0 ? 1.2 : 1/1.2)
            wheel.accepted=true
        }
    }

    Keys.onPressed: event => {
        if (event.key === Qt.Key_Space) { root.spaceHeld=true; event.accepted=true }
        else if (event.key === Qt.Key_Enter || event.key === Qt.Key_Return) { if (root.tool === "select") root.cropSelection(); event.accepted = true }
        else if (event.key === Qt.Key_Delete || event.key === Qt.Key_Backspace) { root.removeSelected(); event.accepted = true }
        else if (event.key === Qt.Key_Escape) { root.selection=Qt.rect(0,0,0,0); root.selectedIndex=-1; drawing.requestPaint(); event.accepted=true }
        else if (event.key === Qt.Key_Z && (event.modifiers & Qt.ControlModifier)) { (event.modifiers & Qt.ShiftModifier) ? root.redo() : root.undo(); event.accepted=true }
        else if (event.key === Qt.Key_B) { root.toolRequested("pixelate"); event.accepted=true }
        else if (event.key === Qt.Key_V) { root.toolRequested("select"); event.accepted=true }
        else if (event.key === Qt.Key_Tab) {
            event.modifiers & Qt.ShiftModifier ? root.copyDarkestHoveredColor() : root.copyHoveredColor()
            event.accepted=true
        } else if (event.key === Qt.Key_C && !(event.modifiers & Qt.ControlModifier) && root.selection.width > 0) {
            root.copyAverageSelectionColor(); event.accepted=true
        } else if (event.key === Qt.Key_C && (event.modifiers & Qt.ControlModifier) && root.selection.width > 0) {
            root.copySelection(); event.accepted=true
        } else if ([Qt.Key_Left,Qt.Key_Right,Qt.Key_Up,Qt.Key_Down].indexOf(event.key) >= 0) {
            const step = event.modifiers & Qt.ShiftModifier ? 10 : 1
            const dx = event.key === Qt.Key_Left ? -step : event.key === Qt.Key_Right ? step : 0
            const dy = event.key === Qt.Key_Up ? -step : event.key === Qt.Key_Down ? step : 0
            if (root.selectedIndex >= 0) {
                const next=root.annotations.slice()
                next[root.selectedIndex]=root.moveAnnotation(next[root.selectedIndex],dx,dy)
                root.annotations=next; drawing.requestPaint()
            } else root.adjustSelection(dx,dy,event.modifiers & Qt.ControlModifier)
            event.accepted=true
        } else if (event.key === Qt.Key_BracketLeft || event.key === Qt.Key_BracketRight) {
            const amount=(event.modifiers & Qt.ShiftModifier ? 10 : 1)*(event.key===Qt.Key_BracketRight ? 1 : -1)
            root.expandSelection(amount); event.accepted=true
        } else if (event.key >= Qt.Key_0 && event.key <= Qt.Key_9 && root.selectedIndex >= 0) {
            const selected=root.annotations[root.selectedIndex]
            const digit=event.key-Qt.Key_0
            if (selected.type === "spotlight" && digit > 0)
                root.updateSelected({darkness:0.12+digit*0.075})
            else if (selected.type === "counter") {
                root.counterInput=(root.counterInput+String(digit)).slice(-2)
                root.updateSelected({value:parseInt(root.counterInput)})
                root.counter=Math.max(root.counter,parseInt(root.counterInput)+1)
                counterInputTimer.restart()
            }
            event.accepted=true
        }
    }
    Keys.onReleased: event => {
        if (event.key === Qt.Key_Space) { root.spaceHeld=false; event.accepted=true }
    }
    Keys.priority: Keys.BeforeItem
}
