import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import "components"

ApplicationWindow {
    id: root
    width: 1180
    height: 760
    minimumWidth: 760
    minimumHeight: 480
    visible: controller.editorVisible
    title: "Shotter"
    color: "#263f52"
    onClosing: close => { close.accepted = false; controller.editorVisible = false }

    property string activeTool: "select"
    property real zoomLevel: 0.75
    property color activeColor: "#ff3b30"
    property real activeThickness: 5
    property bool fillShapes: false
    property bool handDrawn: false
    property var tools: [
        { id:"select", icon:"➤", tip:"Crop / Select (V)" },
        { id:"arrow", icon:"➜", tip:"Arrow" },
        { id:"text", icon:"T", tip:"Text" },
        { id:"ruler", icon:"↔", tip:"Measure" },
        { id:"rect", icon:"□", tip:"Rectangle" },
        { id:"ellipse", icon:"○", tip:"Oval" },
        { id:"freehand", icon:"✎", tip:"Freehand" },
        { id:"highlight", icon:"▰", tip:"Highlighter" },
        { id:"pixelate", icon:"▦", tip:"Pixelate / Blur (B)" },
        { id:"erase", icon:"⌫", tip:"Erase object" },
        { id:"spotlight", icon:"◉", tip:"Spotlight" },
        { id:"counter", icon:"①", tip:"Step counter" },
        { id:"magnifier", icon:"⌕", tip:"Magnifier" },
        { id:"line", icon:"╱", tip:"Line" },
        { id:"color", icon:"◈", tip:"Color picker (Tab)" }
    ]

    menuBar: MenuBar {
        visible: false
        Menu { title: "File" }
    }

    header: Rectangle {
        height: 64
        color: "#fafafa"
        border.color: "#18000000"
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 12
            anchors.rightMargin: 12
            spacing: 3

            Row {
                spacing: 9
                Layout.rightMargin: 12
                Repeater {
                    model: ["#ff5f57", "#dedede", "#28c840"]
                    Rectangle { required property string modelData; width: 14; height: 14; radius: 7; color: modelData; anchors.verticalCenter: parent.verticalCenter }
                }
            }

            ToolButton { text: "▣"; toolTip: "Copy (Ctrl+Shift+C)"; onClicked: editorCanvas.source.toString().length && controller.exportItem(editorCanvas, "copy") }
            ToolButton { text: "▤"; toolTip: "Save (Ctrl+S)"; onClicked: editorCanvas.source.toString().length && controller.exportItem(editorCanvas, "save") }
            ToolButton { text: "⌖"; toolTip: "Pin"; onClicked: editorCanvas.source.toString().length && controller.exportItem(editorCanvas, "pin") }
            ToolButton { text: "☁"; toolTip: "Upload to S3"; onClicked: controller.uploadCurrent() }
            ToolButton { text: "▥"; toolTip: "Add Capture"; onClicked: controller.appendCapture() }

            Rectangle { Layout.leftMargin: 6; Layout.rightMargin: 6; width: 1; Layout.fillHeight: true; Layout.topMargin: 13; Layout.bottomMargin: 13; color: "#dedede" }

            Repeater {
                model: root.width > 1050 ? root.tools : root.tools.slice(0, 8)
                ToolButton {
                    required property var modelData
                    text: modelData.icon
                    toolTip: modelData.tip
                    selected: root.activeTool === modelData.id
                    onClicked: { root.activeTool = modelData.id; editorCanvas.forceActiveFocus() }
                }
            }

            ToolButton {
                visible: root.width <= 1050
                text: "•••"
                toolTip: "More tools"
                onClicked: moreTools.open()
                Menu {
                    id: moreTools
                    y: parent.height
                    Repeater {
                        model: root.tools.slice(8)
                        MenuItem {
                            required property var modelData
                            text: modelData.icon + "  " + modelData.tip
                            onTriggered: root.activeTool = modelData.id
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                width: 116; height: 48; color: "transparent"
                Row {
                    anchors.centerIn: parent; spacing: 8
                    Rectangle { width: 26; height: 26; radius: 13; color: root.activeColor; border.color: "#25000000" }
                    Column {
                        Text { text: root.activeColor.toString().toUpperCase(); color: "#303438"; font.pixelSize: 13 }
                        Text { text: "Tab to copy"; color: "#8b8e91"; font.pixelSize: 11 }
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: colorPopup.open() }
            }
            Rectangle { width: 1; height: 36; color: "#dedede" }
            Rectangle {
                width: 116; height: 48; color: "transparent"
                Column {
                    anchors.centerIn: parent
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: controller.imageSize.width + "×" + controller.imageSize.height + "px"; color: "#303438"; font.pixelSize: 13 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Image size"; color: "#8b8e91"; font.pixelSize: 11 }
                }
                MouseArea { anchors.fill: parent; onClicked: resizePopup.open() }
            }
            Rectangle { width: 1; height: 36; color: "#dedede" }
            Rectangle {
                width: 72; height: 48; color: "transparent"
                Column {
                    anchors.centerIn: parent
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(root.zoomLevel*100) + "%"; color: "#303438"; font.pixelSize: 13 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Zoom"; color: "#8b8e91"; font.pixelSize: 11 }
                }
                MouseArea { anchors.fill: parent; onClicked: root.zoomLevel = root.zoomLevel === 1 ? 0.75 : 1 }
            }
            ToolButton {
                text: "☰"; toolTip: "Shotter menu"
                onClicked: appMenu.open()
                Menu {
                    id: appMenu
                    y: parent.height
                    MenuItem { text: "Capture Screen"; onTriggered: controller.captureScreen() }
                    MenuItem { text: "Capture Area"; onTriggered: controller.captureArea() }
                    MenuItem { text: "Capture Any Window"; onTriggered: controller.captureWindow() }
                    MenuItem { text: "Repeat Area Capture"; onTriggered: controller.repeatArea() }
                    MenuSeparator {}
                    MenuItem { text: "Open File…"; onTriggered: controller.openFile() }
                    MenuItem { text: "Load From Clipboard"; onTriggered: controller.loadClipboard() }
                    MenuItem { text: "Recognize Text"; onTriggered: controller.recognizeText() }
                    MenuItem { text: "Recognize QR"; onTriggered: controller.recognizeQr() }
                    MenuItem { text: "Backdrop…"; onTriggered: backdropPopup.open() }
                    MenuSeparator {}
                    MenuItem { text: "Settings…"; onTriggered: controller.settingsVisible = true }
                    MenuItem { text: "Hide Shotter"; onTriggered: controller.editorVisible = false }
                    MenuItem { text: "Quit"; onTriggered: Qt.quit() }
                }
            }
        }
    }

    Flickable {
        id: viewport
        anchors.fill: parent
        contentWidth: Math.max(width, editorCanvas.width + 100)
        contentHeight: Math.max(height, editorCanvas.height + 100)
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
        ScrollBar.horizontal: ScrollBar { policy: ScrollBar.AsNeeded }

        AnnotationCanvas {
            id: editorCanvas
            x: Math.max(50, (viewport.width - width) / 2)
            y: Math.max(50, (viewport.height - height) / 2)
            source: controller.currentImage
            tool: root.activeTool
            drawColor: root.activeColor
            thickness: root.activeThickness
            fillShapes: root.fillShapes
            handDrawn: root.handDrawn
            zoom: root.zoomLevel
            visible: source.toString().length > 0
            onSampledColor: value => root.activeColor = value
            onMessage: value => localToast.message = value
        }

        Rectangle {
            visible: controller.currentImage.toString().length === 0
            width: 500; height: 310; radius: 22
            x: (viewport.width-width)/2; y: (viewport.height-height)/2
            color: "#ecffffff"; border.color: "#30000000"
            Column {
                anchors.centerIn: parent; spacing: 18
                Rectangle {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: 64; height: 64; radius: 18; color: "#23465e"
                    Text { anchors.centerIn: parent; text: "S"; color: "white"; font.pixelSize: 40; font.bold: true }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Shotter is ready"; color: "#24323c"; font.pixelSize: 24; font.weight: Font.DemiBold }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: "A fast, precise screenshot tool built for Wayland"; color: "#69747b"; font.pixelSize: 14 }
                Row {
                    anchors.horizontalCenter: parent.horizontalCenter; spacing: 10
                    ShotterButton { text: "Capture Area"; onClicked: controller.captureArea() }
                    ShotterButton { text: "Capture Screen"; accent: "#566d7c"; onClicked: controller.captureScreen() }
                    ShotterButton { text: "Open Image"; accent: "#566d7c"; onClicked: controller.openFile() }
                }
                Text { anchors.horizontalCenter: parent.horizontalCenter; text: controller.captureBackend; color: "#8a949b"; font.pixelSize: 12 }
            }
        }

        DropArea {
            anchors.fill: parent
            onDropped: drop => {
                if (drop.hasUrls && drop.urls.length) {
                    // Native file opening is intentionally routed through the standard dialog for now.
                    controller.openFile()
                }
            }
        }
    }

    Rectangle {
        id: objectPanel
        visible: controller.currentImage.toString().length > 0 && ["select","color","erase","pixelate"].indexOf(root.activeTool) < 0
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 76
        anchors.rightMargin: 14
        width: 420
        height: 64
        radius: 9
        color: "#f5f8f8"
        border.color: "#25000000"
        RowLayout {
            anchors.fill: parent; anchors.margins: 10; spacing: 12
            ToolButton { text: "‹"; toolTip: "Close properties"; onClicked: root.activeTool = "select" }
            Rectangle { width: 30; height: 30; radius: 7; color: root.activeColor; border.color: "#40000000"; MouseArea { anchors.fill: parent; onClicked: colorPopup.open() } }
            Slider { Layout.fillWidth: true; from: 1; to: 20; value: root.activeThickness; onMoved: root.activeThickness=value }
            ToolButton { text: "□"; toolTip: "Outline"; selected: !root.fillShapes; onClicked: root.fillShapes=false }
            ToolButton { text: "■"; toolTip: "Filled"; selected: root.fillShapes; onClicked: root.fillShapes=true }
            ToolButton { text: "〰"; toolTip: "Hand-drawn style"; selected: root.handDrawn; onClicked: root.handDrawn=!root.handDrawn }
        }
    }

    Popup {
        id: colorPopup
        x: Math.max(10, root.width - width - 180); y: 64
        width: 260; height: 110; padding: 14
        background: Rectangle { radius: 10; color: "#f8f8f8"; border.color: "#26000000" }
        GridLayout {
            anchors.fill: parent; columns: 7; rowSpacing: 8; columnSpacing: 8
            Repeater {
                model: ["#ff3b30","#ff9500","#ffcc00","#34c759","#00a6a6","#147df5","#5856d6","#af52de","#ff2d55","#ffffff","#c7c7cc","#636366","#1c1c1e","#23465e"]
                Rectangle {
                    required property string modelData
                    width: 26; height: 26; radius: 7; color: modelData; border.color: root.activeColor.toString()===modelData ? "#147df5" : "#44000000"; border.width: root.activeColor.toString()===modelData ? 3 : 1
                    MouseArea { anchors.fill: parent; onClicked: { root.activeColor=modelData; colorPopup.close() } }
                }
            }
        }
    }

    Popup {
        id: resizePopup
        anchors.centerIn: Overlay.overlay
        width: 330; height: 190; modal: true; padding: 20
        background: Rectangle { radius: 14; color: "#fafafa"; border.color: "#30000000" }
        ColumnLayout {
            anchors.fill: parent; spacing: 12
            Text { text: "Resize Screenshot"; font.pixelSize: 18; font.weight: Font.DemiBold }
            RowLayout {
                TextField { id: resizeWidth; Layout.fillWidth: true; text: controller.imageSize.width; validator: IntValidator { bottom: 1; top: 100000 } }
                Text { text: "×" }
                TextField { id: resizeHeight; Layout.fillWidth: true; text: controller.imageSize.height; validator: IntValidator { bottom: 1; top: 100000 } }
            }
            Item { Layout.fillHeight: true }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                Button { text: "Cancel"; onClicked: resizePopup.close() }
                ShotterButton { text: "Resize"; onClicked: { controller.resizeImage(parseInt(resizeWidth.text),parseInt(resizeHeight.text)); editorCanvas.clearAnnotations(); resizePopup.close() } }
            }
        }
    }

    Popup {
        id: backdropPopup
        anchors.centerIn: Overlay.overlay
        width: 430; height: 330; modal: true; padding: 22
        background: Rectangle { radius: 15; color: "#fafafa"; border.color: "#30000000" }
        ColumnLayout {
            anchors.fill: parent; spacing: 10
            Text { text: "Beautiful Background"; font.pixelSize: 19; font.weight: Font.DemiBold }
            Rectangle {
                Layout.fillWidth: true; height: 72; radius: 10
                gradient: Gradient {
                    orientation: Gradient.Horizontal
                    GradientStop { position:0; color:bgOne.text }
                    GradientStop { position:1; color:bgTwo.text }
                }
            }
            RowLayout {
                Text { text:"Colors"; Layout.preferredWidth:70 }
                TextField { id:bgOne; text:"#ff9247"; Layout.fillWidth:true }
                TextField { id:bgTwo; text:"#6c5ce7"; Layout.fillWidth:true }
            }
            RowLayout {
                Text { text:"Padding"; Layout.preferredWidth:70 }
                Slider { id:bgPadding; from:0; to:240; value:72; Layout.fillWidth:true }
                Text { text:Math.round(bgPadding.value)+" px" }
            }
            RowLayout {
                Text { text:"Corners"; Layout.preferredWidth:70 }
                Slider { id:bgRadius; from:0; to:80; value:18; Layout.fillWidth:true }
                Text { text:Math.round(bgRadius.value)+" px" }
            }
            RowLayout {
                Text { text:"Shadow"; Layout.preferredWidth:70 }
                Slider { id:bgShadow; from:0; to:100; value:55; Layout.fillWidth:true }
                Text { text:Math.round(bgShadow.value)+"%" }
            }
            Item { Layout.fillHeight:true }
            RowLayout {
                Layout.alignment:Qt.AlignRight
                Button { text:"Cancel"; onClicked:backdropPopup.close() }
                ShotterButton { text:"Apply"; onClicked:{ controller.applyBackdrop(bgOne.text,bgTwo.text,Math.round(bgPadding.value),Math.round(bgRadius.value),Math.round(bgShadow.value)); editorCanvas.clearAnnotations(); backdropPopup.close() } }
            }
        }
    }

    Toast { id: toast; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 24; message: controller.status }
    Toast { id: localToast; anchors.horizontalCenter: parent.horizontalCenter; anchors.bottom: parent.bottom; anchors.bottomMargin: 68 }

    SettingsWindow { id: settingsWindow; visible: controller.settingsVisible }
    ThumbnailWindow { id: thumbnail }

    Connections {
        target: controller
        function onThumbnailRequested(source) { thumbnail.source=source; thumbnail.x=Screen.width-thumbnail.width-24; thumbnail.y=Screen.height-thumbnail.height-48; thumbnail.show() }
        function onFocusEditorRequested() { root.show(); root.raise(); root.requestActivate(); editorCanvas.forceActiveFocus() }
        function onCurrentImageChanged() {
            const maxW = Math.max(200, root.width - 100), maxH = Math.max(200, root.height - 150)
            root.zoomLevel = Math.min(1, maxW/Math.max(1,controller.imageSize.width), maxH/Math.max(1,controller.imageSize.height))
            editorCanvas.clearAnnotations()
        }
    }

    Shortcut { sequence: "Ctrl+Shift+C"; onActivated: controller.exportItem(editorCanvas,"copy") }
    Shortcut { sequences: [StandardKey.Save]; onActivated: controller.exportItem(editorCanvas,"save") }
    Shortcut { sequences: [StandardKey.SaveAs]; onActivated: controller.exportItem(editorCanvas,"saveAs") }
    Shortcut { sequences: [StandardKey.Open]; onActivated: controller.openFile() }
    Shortcut { sequence: "Ctrl+1"; onActivated: root.zoomLevel=Math.min((root.width-100)/controller.imageSize.width,(root.height-150)/controller.imageSize.height) }
    Shortcut { sequence: "Ctrl+0"; onActivated: root.zoomLevel=1 }
    Shortcut { sequence: "Ctrl++"; onActivated: root.zoomLevel=Math.min(8,root.zoomLevel*1.25) }
    Shortcut { sequence: "Ctrl+-"; onActivated: root.zoomLevel=Math.max(0.05,root.zoomLevel/1.25) }
}
