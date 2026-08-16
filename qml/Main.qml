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
    background: Item {
        Rectangle {
            anchors.fill: parent
            visible: controller.currentImage.toString().length === 0
            gradient: Gradient {
                GradientStop { position: 0; color: "#29495f" }
                GradientStop { position: 0.55; color: "#233f52" }
                GradientStop { position: 1; color: "#1d3546" }
            }
        }
        Rectangle { anchors.fill:parent; visible:controller.currentImage.toString().length>0; color:"#b9bcbd" }
    }
    onClosing: close => { close.accepted = false; controller.editorVisible = false }

    property string activeTool: "select"
    property real zoomLevel: 0.75
    property color activeColor: "#ff0c01"
    property real activeThickness: 5
    property bool fillShapes: false
    property real fillOpacity: 1
    property bool handDrawn: false
    readonly property bool narrowToolbar: width < 960
    readonly property bool compactToolbar: width < 1120
    readonly property int visibleToolCount: width >= 1460 ? tools.length : width >= 1120 ? 9 : width >= 900 ? 6 : 3
    property var tools: [
        { id:"select", icon:"select", tip:"Crop / Select (V)" },
        { id:"arrow", icon:"arrow", tip:"Arrow" },
        { id:"text", icon:"text", tip:"Text" },
        { id:"ruler", icon:"ruler", tip:"Measure" },
        { id:"rect", icon:"rect", tip:"Rectangle" },
        { id:"ellipse", icon:"ellipse", tip:"Oval" },
        { id:"freehand", icon:"freehand", tip:"Freehand" },
        { id:"highlight", icon:"highlight", tip:"Highlighter" },
        { id:"pixelate", icon:"pixelate", tip:"Pixelate / Blur (B)" },
        { id:"erase", icon:"erase", tip:"Erase object" },
        { id:"spotlight", icon:"spotlight", tip:"Spotlight" },
        { id:"counter", icon:"counter", tip:"Step counter" },
        { id:"magnifier", icon:"magnifier", tip:"Magnifier" },
        { id:"line", icon:"line", tip:"Line" },
        { id:"color", icon:"color", tip:"Color picker (Tab)" }
    ]

    menuBar: MenuBar {
        visible: false
        Menu { title: "File" }
    }

    header: Rectangle {
        height: 52
        color: "#f8f8f7"
        border.color: "#160e1a20"
        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 2

            ToolButton { iconName: "copy"; toolTip: "Copy (Ctrl+Shift+C)"; onClicked: editorCanvas.source.toString().length && controller.exportItem(editorCanvas, "copy") }
            ToolButton { iconName: "save"; toolTip: "Save (Ctrl+S)"; onClicked: editorCanvas.source.toString().length && controller.exportItem(editorCanvas, "save") }
            ToolButton { iconName: "pin"; toolTip: "Pin"; onClicked: editorCanvas.source.toString().length && controller.exportItem(editorCanvas, "pin") }
            ToolButton { visible: !root.narrowToolbar; iconName: "upload"; toolTip: "Upload to S3"; onClicked: controller.uploadCurrent() }
            ToolButton { visible: !root.narrowToolbar; iconName: "append"; toolTip: "Add Capture"; onClicked: controller.appendCapture() }

            Rectangle { Layout.leftMargin: 6; Layout.rightMargin: 6; width: 1; Layout.fillHeight: true; Layout.topMargin: 13; Layout.bottomMargin: 13; color: "#dedede" }

            Repeater {
                model: root.tools.slice(0, root.visibleToolCount)
                ToolButton {
                    required property var modelData
                    iconName: modelData.icon
                    toolTip: modelData.tip
                    selected: root.activeTool === modelData.id
                    onClicked: { root.activeTool = modelData.id; editorCanvas.forceActiveFocus() }
                }
            }

            ToolButton {
                visible: root.visibleToolCount < root.tools.length
                iconName: "more"
                toolTip: "More tools"
                onClicked: moreTools.open()
                ShotterMenu {
                    id: moreTools
                    y: parent.height
                    Repeater {
                        model: root.tools.slice(root.visibleToolCount)
                        ShotterMenuItem {
                            required property var modelData
                            text: modelData.tip
                            onTriggered: root.activeTool = modelData.id
                        }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredWidth: root.compactToolbar ? 44 : 116
                Layout.preferredHeight: 46
                color: "transparent"
                Row {
                    anchors.centerIn: parent; spacing: 8
                    Rectangle { width: 25; height: 25; radius: 12.5; color: root.activeColor; border.color: "#30000000"; border.width: 1 }
                    Column {
                        visible: !root.compactToolbar
                        Text { text: root.activeColor.toString().toUpperCase(); color: "#282828"; font.pixelSize: 13 }
                        Text { text: "Tab to copy"; color: "#747474"; font.pixelSize: 11 }
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: colorPopup.open() }
            }
            Rectangle { visible: !root.compactToolbar; width: 1; height: 34; color: "#dedede" }
            Rectangle {
                visible: !root.compactToolbar
                width: 116; height: 48; color: "transparent"
                Column {
                    anchors.centerIn: parent
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: controller.imageSize.width > 0 ? controller.imageSize.width + "×" + controller.imageSize.height + "px" : "No image"; color: "#282828"; font.pixelSize: 13 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Image size"; color: "#747474"; font.pixelSize: 11 }
                }
                MouseArea { anchors.fill: parent; onClicked: resizePopup.open() }
            }
            Rectangle { visible: !root.narrowToolbar; width: 1; height: 34; color: "#dedede" }
            Rectangle {
                visible: !root.narrowToolbar
                width: 72; height: 48; color: "transparent"
                Column {
                    anchors.centerIn: parent
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(root.zoomLevel*100) + "%"; color: "#282828"; font.pixelSize: 13 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Zoom"; color: "#747474"; font.pixelSize: 11 }
                }
                MouseArea { anchors.fill: parent; onClicked: root.zoomLevel = root.zoomLevel === 1 ? 0.75 : 1 }
            }
            ToolButton {
                iconName: "menu"; toolTip: "Shotter menu"
                onClicked: appMenu.open()
                ShotterMenu {
                    id: appMenu
                    y: parent.height
                    ShotterMenuItem { text: "Capture Screen"; onTriggered: controller.captureScreen() }
                    ShotterMenuItem { text: "Capture Area"; onTriggered: controller.captureArea() }
                    ShotterMenuItem { text: "Capture Any Window"; onTriggered: controller.captureWindow() }
                    ShotterMenuItem { text: "Repeat Area Capture"; onTriggered: controller.repeatArea() }
                    MenuSeparator {}
                    ShotterMenuItem { text: "Open File…"; onTriggered: controller.openFile() }
                    ShotterMenuItem { text: "Load From Clipboard"; onTriggered: controller.loadClipboard() }
                    ShotterMenuItem { text: "Recognize Text"; onTriggered: controller.recognizeText() }
                    ShotterMenuItem { text: "Recognize QR"; onTriggered: controller.recognizeQr() }
                    ShotterMenuItem { text: "Backdrop…"; onTriggered: backdropPopup.open() }
                    MenuSeparator {}
                    ShotterMenuItem { text: "Settings…"; onTriggered: controller.settingsVisible = true }
                    ShotterMenuItem { text: "Hide Shotter"; onTriggered: controller.editorVisible = false }
                    ShotterMenuItem { text: "Quit"; onTriggered: Qt.quit() }
                }
            }
        }
        Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: "#20000000" }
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

        Rectangle {
            visible: editorCanvas.visible
            x: editorCanvas.x-7; y: editorCanvas.y-5
            width: editorCanvas.width+14; height: editorCanvas.height+14
            radius: 5; color: "#25000000"
        }
        Rectangle {
            visible: editorCanvas.visible
            x: editorCanvas.x-1; y: editorCanvas.y-1
            width: editorCanvas.width+2; height: editorCanvas.height+2
            color: "#f8f8f8"; border.color: "#35000000"
        }

        AnnotationCanvas {
            id: editorCanvas
            x: Math.max(50, (viewport.width - width) / 2)
            y: Math.max(50, (viewport.height - height) / 2)
            source: controller.currentImage
            tool: root.activeTool
            drawColor: root.activeColor
            thickness: root.activeThickness
            fillShapes: root.fillShapes
            fillOpacity: root.fillOpacity
            handDrawn: root.handDrawn
            zoom: root.zoomLevel
            visible: source.toString().length > 0
            onSampledColor: value => root.activeColor = value
            onMessage: value => localToast.message = value
            onToolRequested: value => root.activeTool = value
            onPanRequested: (dx,dy) => {
                viewport.contentX=Math.max(0,Math.min(viewport.contentWidth-viewport.width,viewport.contentX-dx))
                viewport.contentY=Math.max(0,Math.min(viewport.contentHeight-viewport.height,viewport.contentY-dy))
            }
            onZoomRequested: factor => root.zoomLevel=Math.max(0.05,Math.min(8,root.zoomLevel*factor))
            onSelectedIndexChanged: {
                const annotation = editorCanvas.selectedAnnotation
                if (!annotation) return
                if (annotation.color !== undefined) root.activeColor = annotation.color
                if (annotation.width !== undefined) root.activeThickness = annotation.width
                if (annotation.fill !== undefined) root.fillShapes = annotation.fill
                if (annotation.fillOpacity !== undefined) root.fillOpacity = annotation.fillOpacity
                if (annotation.hand !== undefined) root.handDrawn = annotation.hand
            }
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
        visible: controller.currentImage.toString().length > 0
                 && (editorCanvas.selectedIndex >= 0 || ["select","color","erase","pixelate"].indexOf(root.activeTool) < 0)
        anchors.top: parent.top
        anchors.right: parent.right
        anchors.topMargin: 64
        anchors.rightMargin: 14
        width: Math.min(390, root.width - 28)
        height: 56
        radius: 11
        color: "#f9faf9"
        border.color: "#25000000"
        RowLayout {
            anchors.fill: parent; anchors.margins: 8; spacing: 9
            ToolButton { iconName: "back"; iconSize: 20; toolTip: "Close properties"; onClicked: { editorCanvas.selectedIndex=-1; root.activeTool="select"; editorCanvas.forceActiveFocus() } }
            Rectangle { width: 30; height: 30; radius: 7; color: root.activeColor; border.color: "#40000000"; MouseArea { anchors.fill: parent; onClicked: colorPopup.open() } }
            Slider { Layout.fillWidth: true; from: 1; to: 20; value: root.activeThickness; onMoved: { root.activeThickness=value; editorCanvas.updateSelected({width:value}) } }
            ToolButton { iconName: "outline"; iconSize: 14; toolTip: "Outline"; selected: !root.fillShapes && !root.handDrawn; onClicked: { root.fillShapes=false; root.handDrawn=false; root.fillOpacity=1; editorCanvas.updateSelected({fill:false,hand:false,fillOpacity:1}) } }
            ToolButton { iconName: "translucent"; iconSize: 14; toolTip: "Translucent fill"; selected: root.fillShapes && root.fillOpacity < 1; onClicked: { root.fillShapes=true; root.handDrawn=false; root.fillOpacity=.28; editorCanvas.updateSelected({fill:true,hand:false,fillOpacity:.28}) } }
            ToolButton { iconName: "filled"; iconSize: 14; toolTip: "Opaque fill"; selected: root.fillShapes && root.fillOpacity >= 1; onClicked: { root.fillShapes=true; root.handDrawn=false; root.fillOpacity=1; editorCanvas.updateSelected({fill:true,hand:false,fillOpacity:1}) } }
            ToolButton { iconName: "sketch"; iconSize: 14; toolTip: "Hand-drawn outline"; selected: root.handDrawn; onClicked: { root.fillShapes=false; root.handDrawn=true; root.fillOpacity=1; editorCanvas.updateSelected({fill:false,hand:true,fillOpacity:1}) } }
        }
    }

    Popup {
        id: colorPopup
        x: Math.max(10, root.width - width - 180); y: 58
        width: 260; height: 110; padding: 14
        background: Rectangle { radius: 10; color: "#f8f8f8"; border.color: "#26000000" }
        GridLayout {
            anchors.fill: parent; columns: 7; rowSpacing: 8; columnSpacing: 8
            Repeater {
                model: ["#ff0c01","#ff9500","#ffcc00","#34c759","#00a6a6","#147df5","#5856d6","#af52de","#ff2d55","#ffffff","#c7c7cc","#636366","#1c1c1e","#23465e"]
                Rectangle {
                    required property string modelData
                    width: 26; height: 26; radius: 7; color: modelData; border.color: root.activeColor.toString()===modelData ? "#ff0c01" : "#44000000"; border.width: root.activeColor.toString()===modelData ? 3 : 1
                    MouseArea { anchors.fill: parent; onClicked: { root.activeColor=modelData; editorCanvas.updateSelected({color:modelData}); controller.copyText(modelData.toUpperCase()); localToast.message=modelData.toUpperCase()+" copied"; colorPopup.close() } }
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
        x: root.width-width-18; y: 64
        width: 400; height: 338; modal: false; padding: 20
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
        background: Rectangle { radius: 13; color: "#fafafa"; border.color: "#30000000" }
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
    Shortcut { sequence: "Ctrl+C"; enabled: editorCanvas.selection.width > 0; onActivated: editorCanvas.copySelection() }
    Shortcut { sequence: "Tab"; enabled: controller.currentImage.toString().length > 0; onActivated: editorCanvas.copyHoveredColor() }
    Shortcut { sequence: "Shift+Tab"; enabled: controller.currentImage.toString().length > 0; onActivated: editorCanvas.copyDarkestHoveredColor() }
    Shortcut { sequence: "C"; enabled: editorCanvas.selection.width > 0; onActivated: editorCanvas.copyAverageSelectionColor() }
    Shortcut { sequences: [StandardKey.Save]; onActivated: controller.exportItem(editorCanvas,"save") }
    Shortcut { sequences: [StandardKey.SaveAs]; onActivated: controller.exportItem(editorCanvas,"saveAs") }
    Shortcut { sequences: [StandardKey.Open]; onActivated: controller.openFile() }
    Shortcut { sequence: "Ctrl+1"; onActivated: root.zoomLevel=Math.min((root.width-100)/controller.imageSize.width,(root.height-150)/controller.imageSize.height) }
    Shortcut { sequence: "Ctrl+0"; onActivated: root.zoomLevel=1 }
    Shortcut { sequence: "Ctrl++"; onActivated: root.zoomLevel=Math.min(8,root.zoomLevel*1.25) }
    Shortcut { sequence: "Ctrl+-"; onActivated: root.zoomLevel=Math.max(0.05,root.zoomLevel/1.25) }
}
