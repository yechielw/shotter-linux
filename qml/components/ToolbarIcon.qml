import QtQuick

Item {
    id: root
    property string name: ""
    property color iconColor: "#434b50"
    property real iconSize: 20
    readonly property var assetNames: [
        "append", "arrow", "back", "close", "copy", "counter", "edit", "ellipse",
        "erase", "filled", "freehand", "highlight", "line", "magnifier", "menu",
        "more", "ocr", "outline", "pin", "pixelate", "pref-about", "pref-advanced",
        "pref-general", "pref-hotkeys", "pref-upload", "preview-grip", "rect", "ruler",
        "save", "select", "sketch", "spotlight", "text", "translucent", "upload"
    ]
    readonly property bool hasAsset: assetNames.indexOf(name) >= 0
    implicitWidth: 20
    implicitHeight: 20
    width: 20
    height: 20

    Image {
        anchors.centerIn: parent
        width: root.name === "preview-grip" ? 32 : root.iconSize
        height: root.name === "preview-grip" ? 12 : root.iconSize
        visible: root.hasAsset
        source: root.hasAsset ? Qt.resolvedUrl("../assets/icons/" + root.name + "@2x.png") : ""
        fillMode: Image.PreserveAspectFit
        smooth: true
        mipmap: true
        opacity: root.enabled ? 1 : 0.42
    }

    Canvas {
    id: fallback
    anchors.fill: parent
    visible: !root.hasAsset
    onVisibleChanged: if (visible) requestPaint()
    Connections {
        target: root
        function onNameChanged() { fallback.requestPaint() }
        function onIconColorChanged() { fallback.requestPaint() }
    }

    onPaint: {
        const c = getContext("2d")
        c.reset()
        c.strokeStyle = root.iconColor
        c.fillStyle = root.iconColor
        c.lineWidth = 1.65
        c.lineCap = "round"
        c.lineJoin = "round"
        function path(points, close) {
            c.beginPath(); c.moveTo(points[0], points[1])
            for (let i=2; i<points.length; i+=2) c.lineTo(points[i],points[i+1])
            if (close) c.closePath()
            c.stroke()
        }
        function line(x1,y1,x2,y2) { c.beginPath(); c.moveTo(x1,y1); c.lineTo(x2,y2); c.stroke() }
        function circle(x,y,r) { c.beginPath(); c.arc(x,y,r,0,Math.PI*2); c.stroke() }

        if (root.name === "copy") {
            c.strokeRect(3.5,5.5,10,11); c.strokeRect(7,2.5,9.5,10.5)
        } else if (root.name === "save") {
            c.strokeRect(3,2.5,14,15); c.strokeRect(6,2.5,7.5,5); line(6,13.5,14,13.5)
        } else if (root.name === "pin") {
            path([6,3,14,3,12.5,8,15,10.5,5,10.5,7.5,8],true); line(10,10.5,10,17.5)
        } else if (root.name === "upload") {
            c.beginPath(); c.moveTo(3,13); c.bezierCurveTo(1,9,4,6,7,7); c.bezierCurveTo(8,2,15,3,15.5,8); c.bezierCurveTo(19,8,19,14,15.5,14); c.stroke(); line(10,16.5,10,8); path([7.5,10.5,10,8,12.5,10.5],false)
        } else if (root.name === "append") {
            c.setLineDash([1.5,2.2]); line(2.5,3,2.5,17); line(17.5,3,17.5,17); c.setLineDash([]); c.strokeRect(6,3.5,8,13); line(8,7,12,7)
        } else if (root.name === "select") {
            path([3,2.5,15,10,9.5,11,7.5,16.5],true); line(14.5,3.5,14.5,8); line(12,5.8,17,5.8)
        } else if (root.name === "arrow") {
            line(3,15.5,16,4.5); path([10.5,4.5,16,4.5,16,10],false)
        } else if (root.name === "text") {
            line(4,4,16,4); line(10,4,10,17); line(7,17,13,17)
        } else if (root.name === "ruler") {
            line(2.5,12,17.5,12); line(2.5,9.5,2.5,14.5); line(17.5,9.5,17.5,14.5); line(7,10,7,12); line(13,10,13,12)
        } else if (root.name === "rect") {
            c.strokeRect(3.5,3.5,13,13)
        } else if (root.name === "ellipse") {
            c.beginPath(); c.ellipse(10,10,7,6.5,0,0,Math.PI*2); c.stroke()
        } else if (root.name === "freehand") {
            c.beginPath(); c.moveTo(3,15); c.bezierCurveTo(5,5,8,17,11,8); c.bezierCurveTo(13,3,15,5,17,4); c.stroke()
        } else if (root.name === "highlight") {
            path([4,13,12,5,16,9,8,17,4,17],true); line(3,18,11,18)
        } else if (root.name === "pixelate") {
            for (let yy=3; yy<=13; yy+=5) for (let xx=3; xx<=13; xx+=5) c.strokeRect(xx,yy,4,4)
        } else if (root.name === "erase") {
            path([3,12,10.5,4.5,17,11,10.5,17.5],true); line(7.5,8,14,14.5)
        } else if (root.name === "spotlight") {
            circle(10,10,7); circle(10,10,3); c.beginPath(); c.arc(10,10,1.1,0,Math.PI*2); c.fill()
        } else if (root.name === "counter") {
            circle(10,10,7); c.font="600 10px sans-serif"; c.fillText("1",7.5,13.5)
        } else if (root.name === "magnifier") {
            circle(8.5,8.5,5); line(12.2,12.2,17,17); line(6.5,8.5,10.5,8.5); line(8.5,6.5,8.5,10.5)
        } else if (root.name === "line") {
            line(4,16,16,4)
        } else if (root.name === "color") {
            path([10,2.5,17.5,10,10,17.5,2.5,10],true); circle(10,10,2.5)
        } else if (root.name === "more") {
            for (let x=5; x<=15; x+=5) { c.beginPath(); c.arc(x,10,1.25,0,Math.PI*2); c.fill() }
        } else if (root.name === "menu") {
            line(3,5,17,5); line(3,10,17,10); line(3,15,17,15)
        } else if (root.name === "back") {
            path([12.5,4,6.5,10,12.5,16],false)
        } else if (root.name === "outline") {
            c.strokeRect(3.5,3.5,13,13)
        } else if (root.name === "filled") {
            c.fillRect(3.5,3.5,13,13)
        } else if (root.name === "sketch") {
            c.beginPath(); c.moveTo(2.5,12); c.bezierCurveTo(5,5,7,16,10,9); c.bezierCurveTo(12,4,14,12,17.5,6); c.stroke()
        } else if (root.name === "edit") {
            path([4,16,5,11.5,13.5,3,17,6.5,8.5,15],true); line(11.8,4.8,15.2,8.2)
        } else if (root.name === "ocr") {
            path([6,3,3,3,3,6],false); path([14,3,17,3,17,6],false)
            path([3,14,3,17,6,17],false); path([17,14,17,17,14,17],false)
            line(6,8,14,8); line(6,11,14,11); line(6,14,11,14)
        } else if (root.name === "close") {
            line(4.5,4.5,15.5,15.5); line(15.5,4.5,4.5,15.5)
        } else if (root.name === "settings") {
            circle(10,10,3); circle(10,10,7); line(10,1,10,4); line(10,16,10,19); line(1,10,4,10); line(16,10,19,10)
        } else if (root.name === "keyboard") {
            c.strokeRect(2.5,5,15,10); for (let x=5; x<=15; x+=3.3) line(x,8,x+0.1,8); line(6,12,14,12)
        } else if (root.name === "advanced") {
            line(4,3,4,17); line(10,3,10,17); line(16,3,16,17); circle(4,7,2); circle(10,13,2); circle(16,8,2)
        } else if (root.name === "info") {
            circle(10,10,7); line(10,9,10,14); c.beginPath(); c.arc(10,6.3,1,0,Math.PI*2); c.fill()
        }
    }
    }
}
