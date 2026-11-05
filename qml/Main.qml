import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import QtQml.Models
import "components"

ApplicationWindow {
    id: root
    width: 960
    height: 540
    minimumWidth: 320
    minimumHeight: 200
    flags: Qt.Window | Qt.FramelessWindowHint
    visible: controller.editorVisible
    title: "Shotter"
    color: "transparent"
    background: Rectangle {
        radius: 14
        color: "#263f52"
        border.color: "#33000000"
        gradient: Gradient {
            GradientStop { position: 0; color: "#29495f" }
            GradientStop { position: 0.55; color: "#233f52" }
            GradientStop { position: 1; color: "#1d3546" }
        }
        Rectangle {
            anchors.fill: parent
            radius: 14
            visible: controller.currentImage.toString().length > 0
            color: "#29495b"
            border.color: "#33000000"
        }
    }
    onClosing: close => { close.accepted = false; controller.editorVisible = false }

    property string activeTool: "select"
    property real zoomLevel: 0.75
    property color activeColor: "#ff0c01"
    property color hoveredColor: "#ffffff"
    readonly property bool textInputActive: activeFocusItem instanceof TextInput || activeFocusItem instanceof TextEdit
    readonly property bool ocrActive: controller.ocrBusy || controller.ocrWords.length > 0
    readonly property bool selectionMode: !ocrActive && activeTool === "select"
        && editorCanvas.selectedIndex < 0 && editorCanvas.selection.width > 0 && editorCanvas.selection.height > 0
    readonly property bool validAreaSelection: selectionMode
        && editorCanvas.selection.x < controller.imageSize.width && editorCanvas.selection.y < controller.imageSize.height
        && editorCanvas.selection.x + editorCanvas.selection.width > 0 && editorCanvas.selection.y + editorCanvas.selection.height > 0
    onSelectionModeChanged: if (!selectionMode) selectionMenu.close()
    property real activeThickness: 5
    property bool fillShapes: false
    property real fillOpacity: 1
    property bool handDrawn: false
    function zoomToSelection(corner) {
        const s=editorCanvas.selection
        if (s.width < 1 || s.height < 1) return
        zoomLevel = corner ? 4 : Math.max(.05,Math.min(8,(viewport.width-80)/s.width,(viewport.height-80)/s.height))
        Qt.callLater(function() {
            const px=corner === "top-left" ? s.x : corner === "bottom-right" ? s.x+s.width : s.x+s.width/2
            const py=corner === "top-left" ? s.y : corner === "bottom-right" ? s.y+s.height : s.y+s.height/2
            viewport.contentX=Math.max(0,Math.min(viewport.contentWidth-viewport.width,editorCanvas.x+px*zoomLevel-viewport.width/2))
            viewport.contentY=Math.max(0,Math.min(viewport.contentHeight-viewport.height,editorCanvas.y+py*zoomLevel-viewport.height/2))
        })
    }
    function dispatch(action) {
        editorCanvas.finishText()
        if (action === "selection-actions") {
            if (selectionMode) selectionMenu.popup(Math.max(0, root.width / 2 - selectionMenu.width / 2), 4)
            return
        }
        if (action.indexOf("tool-") === 0) { controller.dismissOcr(); activeTool=action.slice(5); editorCanvas.forceActiveFocus(); return }
        if (ocrActive && action === "copy-selection") { ocrOverlay.copySelection(); return }
        if (ocrActive && action === "select-all") { ocrOverlay.selectAll(); return }
        if (ocrActive && action === "deselect") { ocrOverlay.clearSelection(); return }
        if (action === "dismiss-ocr") { controller.dismissOcr(); return }
        if (action === "add-capture") {
            if (controller.imageSize.width>0) controller.exportItem(editorCanvas,"append")
            else controller.captureArea()
            return
        }
        if (action === "toggle-snapping") { controller.setSetting("editor/snapping",!controller.setting("editor/snapping",true)); return }
        if (action === "toggle-similar-snapping") { controller.setSetting("editor/similarSnapping",!controller.setting("editor/similarSnapping",false)); return }
        if (controller.imageSize.width < 1) return
        if (["copy","save","save-as","pin","upload","print","rasterize"].indexOf(action)>=0) {
            if (action === "rasterize") editorCanvas.remember()
            controller.exportItem(editorCanvas,action === "save-as" ? "saveAs" : action)
        } else if (action === "extract-text") controller.recognizeText(editorCanvas.selection)
        else if (action === "extract-qr") controller.recognizeQr(editorCanvas.selection)
        else if (action === "undo") editorCanvas.undo()
        else if (action === "redo") editorCanvas.redo()
        else if (action === "delete") editorCanvas.removeSelected()
        else if (action === "duplicate") editorCanvas.duplicateSelected()
        else if (action === "copy-selection") editorCanvas.copySelection()
        else if (action === "copy-color") editorCanvas.copyHoveredColor()
        else if (action === "copy-text-color") editorCanvas.copyDarkestHoveredColor()
        else if (action === "copy-average-color") editorCanvas.copyAverageSelectionColor()
        else if (action === "select-all") { activeTool="select"; editorCanvas.selectedIndex=-1; editorCanvas.selection=Qt.rect(0,0,controller.imageSize.width,controller.imageSize.height) }
        else if (action === "deselect") { editorCanvas.selectedIndex=-1; editorCanvas.selection=Qt.rect(0,0,0,0) }
        else if (action === "crop") editorCanvas.cropSelection()
        else if (action === "uncrop") editorCanvas.uncrop()
        else if (action === "resize") resizePopup.open()
        else if (action === "backdrop") backdropPopup.open()
        else if (action === "zoom-in") zoomLevel=Math.min(8,zoomLevel*1.25)
        else if (action === "zoom-out") zoomLevel=Math.max(.05,zoomLevel/1.25)
        else if (action === "zoom-100") zoomLevel=1
        else if (action === "zoom-fit") zoomLevel=Math.max(.05,Math.min(8,(viewport.width-100)/controller.imageSize.width,(viewport.height-100)/controller.imageSize.height))
        else if (action === "zoom-selection") zoomToSelection("")
        else if (action === "selection-top-left") zoomToSelection("top-left")
        else if (action === "selection-bottom-right") zoomToSelection("bottom-right")
        else if (action.indexOf("nudge-") === 0) editorCanvas.nudge(action === "nudge-left" ? -1 : action === "nudge-right" ? 1 : 0,action === "nudge-up" ? -1 : action === "nudge-down" ? 1 : 0)
        else if (action === "selection-expand" || action === "selection-shrink") editorCanvas.expandSelection(action === "selection-expand" ? 1 : -1)
        else if (action.indexOf("selection-") === 0) editorCanvas.adjustSelection(action === "selection-wider" ? 1 : action === "selection-narrower" ? -1 : 0,action === "selection-taller" ? 1 : action === "selection-shorter" ? -1 : 0,true)
        editorCanvas.forceActiveFocus()
    }
    readonly property bool narrowToolbar: width < 600
    readonly property bool compactToolbar: width < 660
    readonly property int visibleToolCount: Math.max(0, Math.min(
        width >= 1200 ? tools.length : 7,
        Math.floor((width - (compactToolbar ? (narrowToolbar ? 210 : 330) : 480)) / 32)))
    property var tools: [
        { id:"select", icon:"select", tip:"Crop / Select (V)" },
        { id:"arrow", icon:"arrow", tip:"Arrow (A)", key:"A" },
        { id:"text", icon:"text", tip:"Text (T)", key:"T" },
        { id:"ruler", icon:"ruler", tip:"Measure" },
        { id:"rect", icon:"rect", tip:"Rectangle (R)", key:"R" },
        { id:"magnifier", icon:"magnifier", tip:"Magnifier (M)", key:"M" },
        { id:"freehand", icon:"freehand", tip:"Freehand Drawing (D)", key:"D" },
        { id:"highlight", icon:"highlight", tip:"Highlighter (H)", key:"H" },
        { id:"pixelate", icon:"pixelate", tip:"Pixelate / Blur (B)" },
        { id:"erase", icon:"erase", tip:"Erase object" },
        { id:"spotlight", icon:"spotlight", tip:"Spotlight (S)", key:"S" },
        { id:"counter", icon:"counter", tip:"Counter (C)", key:"C" },
        { id:"ellipse", icon:"ellipse", tip:"Oval (O)", key:"O" },
        { id:"line", icon:"line", tip:"Line (L)", key:"L" },
        { id:"color", icon:"color", tip:"Color picker (Tab)" }
    ]

    // The original has a separate Crop / Recognize Text or QR selection toolbar.
    // Share one menu between that toolbar, the marquee context menu and CLI.
    ShotterMenu {
        id: selectionMenu
        objectName: "selectionMenu"
        parent: root.contentItem
        implicitWidth: Math.min(300, root.width - 20)
        ShotterMenuItem { objectName: "selectionExtractText"; text: "Extract Text from Selection\tCtrl+O"; enabled: root.validAreaSelection; onTriggered: root.dispatch("extract-text") }
        ShotterMenuItem { objectName: "selectionExtractQr"; text: "Extract QR Code from Selection"; enabled: root.validAreaSelection; onTriggered: root.dispatch("extract-qr") }
        MenuSeparator {}
        ShotterMenuItem { text: "Copy Selection\tCtrl+C"; enabled: root.validAreaSelection; onTriggered: root.dispatch("copy-selection") }
        ShotterMenuItem { text: "Crop to Selection\tEnter"; enabled: root.validAreaSelection; onTriggered: root.dispatch("crop") }
        MenuSeparator {}
        ShotterMenuItem { text: "Clear Selection"; onTriggered: root.dispatch("deselect") }
    }

    // These commands live in the overflow menu, not in a second title/menu row.
    ShotterMenu {
        id: editorCommands
        title: "Editor actions"
        ShotterMenu {
            title: "File"
            ShotterMenuItem { text: "Open File…\tCtrl+Shift+O"; onTriggered: controller.openFile() }
            ShotterMenuItem { text: "Load From Clipboard\tCtrl+Shift+V"; onTriggered: controller.loadClipboard() }
            MenuSeparator {}
            ShotterMenuItem { text: "Copy Image\tCtrl+Shift+C"; onTriggered: root.dispatch("copy") }
            ShotterMenuItem { text: "Save Image\tCtrl+S"; onTriggered: root.dispatch("save") }
            ShotterMenuItem { text: "Save Image As…\tCtrl+Shift+S"; onTriggered: root.dispatch("save-as") }
            ShotterMenuItem { text: "Pin to Screen\tCtrl+P"; onTriggered: root.dispatch("pin") }
            ShotterMenuItem { text: "Upload Image\tCtrl+E"; onTriggered: root.dispatch("upload") }
            ShotterMenuItem { text: "Print…\tCtrl+Shift+P"; onTriggered: root.dispatch("print") }
            MenuSeparator {}
            ShotterMenuItem { text: "Settings…"; onTriggered: controller.settingsVisible=true }
            ShotterMenuItem { text: "Close Editor\tEsc"; onTriggered: controller.editorVisible=false }
        }
        ShotterMenu {
            title: "Edit"
            ShotterMenuItem { text: "Undo\tCtrl+Z"; enabled: editorCanvas.undoStack.length>0; onTriggered: root.dispatch("undo") }
            ShotterMenuItem { text: "Redo\tCtrl+Shift+Z"; enabled: editorCanvas.redoStack.length>0; onTriggered: root.dispatch("redo") }
            MenuSeparator {}
            ShotterMenuItem { text: "Copy Selection\tCtrl+C"; onTriggered: root.dispatch("copy-selection") }
            ShotterMenuItem { text: "Duplicate Object\tCtrl+D"; enabled: editorCanvas.selectedIndex>=0; onTriggered: root.dispatch("duplicate") }
            ShotterMenuItem { text: "Delete\tDelete"; onTriggered: root.dispatch("delete") }
            ShotterMenuItem { text: "Select All\tCtrl+A"; onTriggered: root.dispatch("select-all") }
            MenuSeparator {}
            ShotterMenuItem { text: "Crop to Selection\tEnter"; onTriggered: root.dispatch("crop") }
            ShotterMenuItem { text: "Reset Crop"; onTriggered: root.dispatch("uncrop") }
            ShotterMenuItem { text: "Rasterize (Merge) Image"; onTriggered: root.dispatch("rasterize") }
            ShotterMenuItem { text: "Resize Image…"; onTriggered: root.dispatch("resize") }
            ShotterMenuItem { text: "Backdrop…"; onTriggered: root.dispatch("backdrop") }
            MenuSeparator {}
            ShotterMenuItem { text: "Extract Text\tCtrl+O"; onTriggered: root.dispatch("extract-text") }
            ShotterMenuItem { text: "Extract QR Code"; onTriggered: root.dispatch("extract-qr") }
            ShotterMenuItem { text: "Copy Pixel Color\tTab"; onTriggered: root.dispatch("copy-color") }
            ShotterMenuItem { text: "Copy Text Color\tShift+Tab"; onTriggered: root.dispatch("copy-text-color") }
            ShotterMenuItem { text: "Copy Average Color\tC"; onTriggered: root.dispatch("copy-average-color") }
        }
        ShotterMenu {
            title: "Draw"
            Repeater {
                model: root.tools
                ShotterMenuItem { required property var modelData; text: modelData.tip; onTriggered: root.dispatch("tool-"+modelData.id) }
            }
            MenuSeparator {}
            ShotterMenuItem { text: "Add Capture"; onTriggered: root.dispatch("add-capture") }
            ShotterMenuItem { text: "Snap to Objects"; checkable:true; checked:controller.setting("editor/snapping",true); onTriggered:root.dispatch("toggle-snapping") }
            ShotterMenuItem { text: "Snap to Similar Objects"; checkable:true; checked:controller.setting("editor/similarSnapping",false); onTriggered:root.dispatch("toggle-similar-snapping") }
        }
        ShotterMenu {
            title: "Zoom"
            ShotterMenuItem { text: "Zoom In\tCtrl++"; onTriggered: root.dispatch("zoom-in") }
            ShotterMenuItem { text: "Zoom Out\tCtrl+-"; onTriggered: root.dispatch("zoom-out") }
            ShotterMenuItem { text: "Zoom To Fit\tCtrl+1"; onTriggered: root.dispatch("zoom-fit") }
            ShotterMenuItem { text: "Zoom To 100%\tCtrl+0"; onTriggered: root.dispatch("zoom-100") }
            ShotterMenuItem { text: "Zoom To Selection\tCtrl+2"; onTriggered: root.dispatch("zoom-selection") }
            ShotterMenuItem { text: "Selection Top Left\tQ"; onTriggered: root.dispatch("selection-top-left") }
            ShotterMenuItem { text: "Selection Bottom Right\tW"; onTriggered: root.dispatch("selection-bottom-right") }
        }
    }

    header: Item {
        objectName: "editorToolbar"
        height: 52
        Rectangle {
            anchors.fill: parent
            radius: 14
            color: "#f8f8f7"
            border.color: "#160e1a20"
        }
        Rectangle {
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.bottom: parent.bottom
            height: 14
            color: "#f8f8f7"
        }
        RowLayout {
            objectName: "editorToolbarRow"
            anchors.fill: parent
            anchors.leftMargin: 10
            anchors.rightMargin: 10
            spacing: 2

            ToolButton { iconName: "copy"; toolTip: "Copy (Ctrl+Shift+C)"; onClicked: root.dispatch("copy") }
            ToolButton { iconName: "save"; toolTip: "Save (Ctrl+S)"; onClicked: root.dispatch("save") }
            ToolButton { iconName: "pin"; toolTip: "Pin"; onClicked: root.dispatch("pin") }
            ToolButton { visible: !root.narrowToolbar; iconName: "upload"; toolTip: "Upload to S3"; onClicked: root.dispatch("upload") }
            ToolButton { visible: !root.narrowToolbar; iconName: "append"; toolTip: "Add Capture"; onClicked: root.dispatch("add-capture") }

            Rectangle { Layout.leftMargin: 6; Layout.rightMargin: 6; width: 1; Layout.fillHeight: true; Layout.topMargin: 13; Layout.bottomMargin: 13; color: "#dedede" }

            Repeater {
                model: root.selectionMode ? [] : root.tools.slice(0, root.visibleToolCount)
                ToolButton {
                    required property var modelData
                    iconName: modelData.icon
                    toolTip: modelData.tip
                    selected: root.activeTool === modelData.id
                    onClicked: root.dispatch("tool-" + modelData.id)
                }
            }

            ToolButton {
                objectName: "selectionCropButton"
                visible: root.selectionMode
                enabled: root.validAreaSelection
                implicitWidth: root.narrowToolbar ? 30 : 48
                text: "Crop"; font.pixelSize: 12
                iconName: root.narrowToolbar ? "select" : ""
                toolTip: "Crop to selection (Enter)"
                onClicked: root.dispatch("crop")
            }
            ToolButton {
                id: selectionRecognition
                objectName: "selectionRecognitionButton"
                visible: root.selectionMode
                iconName: "ocr"
                toolTip: "Extract text or QR code from selection"
                onClicked: {
                    const p = mapToItem(root.contentItem, 0, height)
                    selectionMenu.popup(p.x, p.y + 4)
                }
            }
            ToolButton {
                objectName: "selectionClearButton"
                visible: root.selectionMode
                iconName: "close"
                toolTip: "Clear selection"
                onClicked: root.dispatch("deselect")
            }

            ToolButton {
                iconName: "more"
                toolTip: "More tools and actions"
                onClicked: moreTools.open()
                ShotterMenu {
                    id: moreTools
                    objectName: "editorOverflow"
                    y: parent.height
                    Component.onCompleted: addMenu(editorCommands)
                    Repeater {
                        model: root.selectionMode ? root.tools : root.tools.slice(root.visibleToolCount)
                        ShotterMenuItem {
                            required property var modelData
                            text: modelData.tip
                            onTriggered: root.dispatch("tool-" + modelData.id)
                        }
                    }
                    MenuSeparator { visible: root.visibleToolCount < root.tools.length }
                    ShotterMenuItem { objectName: "extractTextAction"; text: root.selectionMode ? "Extract Text from Selection" : "Extract Text"; onTriggered: root.dispatch("extract-text") }
                    ShotterMenuItem { objectName: "extractQrAction"; text: root.selectionMode ? "Extract QR Code from Selection" : "Extract QR Code"; onTriggered: root.dispatch("extract-qr") }
                    ShotterMenu {
                        title: "Actions"
                        ShotterMenuItem { text: "Capture Screen"; onTriggered: controller.captureScreen() }
                        ShotterMenuItem { text: "Capture Area"; onTriggered: controller.captureArea() }
                        ShotterMenuItem { text: "Capture Any Window"; onTriggered: controller.captureWindow() }
                        ShotterMenuItem { text: "Repeat Area Capture"; onTriggered: controller.repeatArea() }
                        MenuSeparator {}
                        ShotterMenuItem { text: "Open File…"; onTriggered: controller.openFile() }
                        ShotterMenuItem { text: "Load From Clipboard"; onTriggered: controller.loadClipboard() }
                        ShotterMenuItem { text: "Backdrop…"; onTriggered: backdropPopup.open() }
                        MenuSeparator {}
                        ShotterMenuItem { text: "Settings…"; onTriggered: controller.settingsVisible = true }
                        ShotterMenuItem { text: "Hide Shotter"; onTriggered: controller.editorVisible = false }
                        ShotterMenuItem { text: "Quit"; onTriggered: Qt.quit() }
                    }
                }
            }

            Item { Layout.fillWidth: true }

            Rectangle {
                Layout.preferredWidth: root.compactToolbar ? 30 : 100
                Layout.preferredHeight: 46
                color: "transparent"
                Row {
                    anchors.centerIn: parent; spacing: 8
                    Rectangle { width: 18; height: 18; radius: 9; anchors.verticalCenter: parent.verticalCenter; color: root.hoveredColor; border.color: "#18000000"; border.width: 1 }
                    Column {
                        objectName: "colorReadout"
                        visible: !root.compactToolbar
                        Text { text: root.hoveredColor.toString().toUpperCase(); color: "#282828"; font.pixelSize: 11 }
                        Text { text: "Tab to copy"; color: "#747474"; font.pixelSize: 10 }
                    }
                }
                MouseArea { anchors.fill: parent; onClicked: colorMenu.open() }
                ShotterMenu {
                    id: colorMenu; y: parent.height
                    ShotterMenuItem { text: "Copy Pixel Color\tTab"; onTriggered: root.dispatch("copy-color") }
                    ShotterMenuItem { text: "Copy Text Color\tShift+Tab"; onTriggered: root.dispatch("copy-text-color") }
                    ShotterMenuItem { text: "Copy Average Color\tC"; onTriggered: root.dispatch("copy-average-color") }
                }
            }
            Rectangle { visible: !root.compactToolbar; width: 1; height: 28; color: "#e3e3e3" }
            Rectangle {
                objectName: "imageSizeReadout"
                visible: !root.compactToolbar
                width: 94; height: 46; color: "transparent"
                Column {
                    anchors.centerIn: parent
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: controller.imageSize.width > 0 ? controller.imageSize.width + "×" + controller.imageSize.height + "px" : "No image"; color: "#282828"; font.pixelSize: 11 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Image size"; color: "#747474"; font.pixelSize: 10 }
                }
                MouseArea { anchors.fill: parent; onClicked: resizePopup.open() }
            }
            Rectangle { visible: !root.narrowToolbar; width: 1; height: 28; color: "#e3e3e3" }
            Rectangle {
                objectName: "zoomReadout"
                visible: !root.narrowToolbar
                width: 54; height: 46; color: "transparent"
                Column {
                    anchors.centerIn: parent
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: Math.round(root.zoomLevel*100) + "%"; color: "#282828"; font.pixelSize: 11 }
                    Text { anchors.horizontalCenter: parent.horizontalCenter; text: "Zoom"; color: "#747474"; font.pixelSize: 10 }
                }
                MouseArea { anchors.fill: parent; onClicked: root.zoomLevel = root.zoomLevel === 1 ? 0.75 : 1 }
            }
        }
        Rectangle { anchors.left: parent.left; anchors.right: parent.right; anchors.bottom: parent.bottom; height: 1; color: "#20000000" }
    }

    Flickable {
        id: viewport
        anchors.fill: parent
        anchors.bottomMargin: 14
        anchors.leftMargin: 1
        anchors.rightMargin: 1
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
            objectName: "editorCanvas"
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
            enabled: !root.ocrActive
            onSampledColor: value => root.activeColor = value
            onHoveredColor: value => root.hoveredColor = value
            onMessage: value => localToast.message = value
            onToolRequested: value => root.activeTool = value
            onSelectionMenuRequested: (x,y) => {
                const p = editorCanvas.mapToItem(root.contentItem, x, y)
                if (root.selectionMode) selectionMenu.popup(p.x, p.y)
            }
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

        OcrOverlay {
            id: ocrOverlay
            objectName: "ocrOverlay"
            x: editorCanvas.x; y: editorCanvas.y
            width: editorCanvas.width; height: editorCanvas.height
            visible: root.ocrActive
            words: controller.ocrWords
            zoom: root.zoomLevel
            onCopyRequested: text => controller.copyText(text)
            onZoomRequested: factor => root.zoomLevel = Math.max(.05, Math.min(8, root.zoomLevel * factor))
            onPanRequested: (dx, dy) => {
                viewport.contentX = Math.max(0, Math.min(viewport.contentWidth - viewport.width, viewport.contentX - dx))
                viewport.contentY = Math.max(0, Math.min(viewport.contentHeight - viewport.height, viewport.contentY - dy))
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
                    controller.openPath(drop.urls[0].toString())
                    drop.acceptProposedAction()
                }
            }
        }
    }

    Rectangle {
        id: objectPanel
        property string styleTool: editorCanvas.selectedAnnotation ? editorCanvas.selectedAnnotation.type : root.activeTool
        readonly property bool shapeStyles: ["rect","ellipse"].indexOf(styleTool)>=0
        visible: !root.ocrActive && controller.currentImage.toString().length > 0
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
            ToolButton { visible: objectPanel.shapeStyles || objectPanel.styleTool === "arrow"; iconName: "outline"; iconSize: 14; toolTip: "Outline"; selected: !root.fillShapes && !root.handDrawn; onClicked: { root.fillShapes=false; root.handDrawn=false; root.fillOpacity=1; editorCanvas.updateSelected({fill:false,hand:false,fillOpacity:1}) } }
            ToolButton { visible: objectPanel.shapeStyles; iconName: "translucent"; iconSize: 14; toolTip: "Translucent fill"; selected: root.fillShapes && root.fillOpacity < 1; onClicked: { root.fillShapes=true; root.handDrawn=false; root.fillOpacity=.28; editorCanvas.updateSelected({fill:true,hand:false,fillOpacity:.28}) } }
            ToolButton { visible: objectPanel.shapeStyles; iconName: "filled"; iconSize: 14; toolTip: "Opaque fill"; selected: root.fillShapes && root.fillOpacity >= 1; onClicked: { root.fillShapes=true; root.handDrawn=false; root.fillOpacity=1; editorCanvas.updateSelected({fill:true,hand:false,fillOpacity:1}) } }
            ToolButton { visible: objectPanel.shapeStyles || objectPanel.styleTool === "arrow"; iconName: "sketch"; iconSize: 14; toolTip: "Hand-drawn outline"; selected: root.handDrawn; onClicked: { root.fillShapes=false; root.handDrawn=true; root.fillOpacity=1; editorCanvas.updateSelected({fill:false,hand:true,fillOpacity:1}) } }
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
                    MouseArea { anchors.fill: parent; onClicked: { root.activeColor=modelData; editorCanvas.updateSelected({color:modelData}); colorPopup.close() } }
                }
            }
        }
    }

    Popup {
        id: resizePopup
        anchors.centerIn: Overlay.overlay
        width: 330; height: 225; modal: true; padding: 20
        property real aspectRatio: 1
        onOpened: {
            aspectRatio=controller.imageSize.width/Math.max(1,controller.imageSize.height)
            resizeWidth.text=controller.imageSize.width; resizeHeight.text=controller.imageSize.height
        }
        background: Rectangle { radius: 14; color: "#fafafa"; border.color: "#30000000" }
        ColumnLayout {
            anchors.fill: parent; spacing: 12
            Text { text: "Resize Screenshot"; font.pixelSize: 18; font.weight: Font.DemiBold }
            RowLayout {
                TextField {
                    id: resizeWidth; Layout.fillWidth: true; text: controller.imageSize.width
                    validator: IntValidator { bottom: 1; top: 100000 }
                    onTextEdited: if(keepAspect.checked && acceptableInput) resizeHeight.text=Math.max(1,Math.round(Number(text)/resizePopup.aspectRatio))
                }
                Text { text: "×" }
                TextField {
                    id: resizeHeight; Layout.fillWidth: true; text: controller.imageSize.height
                    validator: IntValidator { bottom: 1; top: 100000 }
                    onTextEdited: if(keepAspect.checked && acceptableInput) resizeWidth.text=Math.max(1,Math.round(Number(text)*resizePopup.aspectRatio))
                }
            }
            CheckBox { id:keepAspect; text:"Keep aspect ratio"; checked:true }
            Item { Layout.fillHeight: true }
            RowLayout {
                Layout.alignment: Qt.AlignRight
                Button { text: "Cancel"; onClicked: resizePopup.close() }
                ShotterButton { text: "Resize"; enabled:resizeWidth.acceptableInput && resizeHeight.acceptableInput; onClicked: { editorCanvas.resizeDocument(parseInt(resizeWidth.text),parseInt(resizeHeight.text)); resizePopup.close() } }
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
                ShotterButton { text:"Apply"; onClicked:{ editorCanvas.backdrop(bgOne.text,bgTwo.text,Math.round(bgPadding.value),Math.round(bgRadius.value),Math.round(bgShadow.value)); backdropPopup.close() } }
            }
        }
    }

    Rectangle {
        visible: root.ocrActive
        anchors.top: parent.top; anchors.topMargin: 10
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(parent.width - 24, ocrControls.implicitWidth + 20)
        height: 36; radius: 6
        color: "#f8f8f7"; border.color: "#cdd2d5"
        RowLayout {
            id: ocrControls
            anchors.fill: parent; anchors.leftMargin: 10; anchors.rightMargin: 6
            spacing: 10
            Text {
                Layout.fillWidth: true; elide: Text.ElideRight
                text: controller.ocrBusy ? "Recognizing text…" : "Drag to select text"
                font.pixelSize: 12; color: "#454b50"
            }
            Button { text: "Copy"; font.pixelSize: 12; implicitHeight: 26; enabled: ocrOverlay.selectedText.length > 0; onClicked: ocrOverlay.copySelection() }
            Button { text: controller.ocrBusy ? "Cancel" : "Done"; font.pixelSize: 12; implicitHeight: 26; onClicked: root.dispatch("dismiss-ocr") }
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
        function onEditorActionRequested(action) { root.dispatch(action) }
        function onOcrChanged() { if (controller.ocrWords.length) ocrOverlay.forceActiveFocus() }
        function onRasterized() { editorCanvas.annotations=[]; editorCanvas.selectedIndex=-1 }
        function onDocumentLoaded() {
            const maxW = Math.max(200, root.width - 100), maxH = Math.max(200, root.height - 150)
            root.zoomLevel = Math.min(1, maxW/Math.max(1,controller.imageSize.width), maxH/Math.max(1,controller.imageSize.height))
            editorCanvas.clearAnnotations()
        }
    }

    Shortcut { sequence: "Ctrl+Shift+C"; onActivated: root.dispatch("copy") }
    Shortcut { sequence: "Ctrl+C"; enabled: (root.ocrActive || editorCanvas.selection.width > 0) && !root.textInputActive; onActivated: root.dispatch("copy-selection") }
    Shortcut { sequence: "Tab"; enabled: !root.ocrActive && controller.currentImage.toString().length > 0 && !root.textInputActive; onActivated: editorCanvas.copyHoveredColor() }
    Shortcut { sequence: "Shift+Tab"; enabled: !root.ocrActive && controller.currentImage.toString().length > 0 && !root.textInputActive; onActivated: editorCanvas.copyDarkestHoveredColor() }
    Shortcut { sequence: "C"; enabled: !root.ocrActive && editorCanvas.selection.width > 0 && !root.textInputActive; onActivated: editorCanvas.copyAverageSelectionColor() }
    Instantiator {
        model: root.tools.filter(t => t.key !== undefined)
        delegate: Shortcut {
            required property var modelData
            sequence: modelData.key
            enabled: !root.ocrActive && !root.textInputActive && (modelData.key !== "C" || editorCanvas.selection.width <= 0)
            onActivated: root.dispatch("tool-"+modelData.id)
        }
    }
    Shortcut { sequence: "V"; enabled: !root.ocrActive && !root.textInputActive; onActivated: root.dispatch("tool-select") }
    Shortcut { sequence: "B"; enabled: !root.ocrActive && !root.textInputActive; onActivated: root.dispatch("tool-pixelate") }
    Shortcut { sequence: "Ctrl+P"; onActivated: root.dispatch("pin") }
    Shortcut { sequence: "Ctrl+E"; onActivated: root.dispatch("upload") }
    Shortcut { sequence: "Ctrl+Shift+P"; onActivated: root.dispatch("print") }
    Shortcut { sequence: "Ctrl+,"; onActivated: controller.settingsVisible=true }
    Shortcut { sequences: [StandardKey.Save]; onActivated: root.dispatch("save") }
    Shortcut { sequences: [StandardKey.SaveAs]; onActivated: root.dispatch("save-as") }
    Shortcut { sequence: "Escape"; onActivated: { editorCanvas.finishText(); controller.editorVisible=false } }
    Shortcut { sequence: "Ctrl+W"; onActivated: controller.editorVisible=false }
    Shortcut { sequence: "Ctrl+Shift+O"; onActivated: controller.openFile() }
    Shortcut { sequence: "Ctrl+Shift+V"; onActivated: controller.loadClipboard() }
    Shortcut { sequence: "Ctrl+O"; onActivated: root.dispatch("extract-text") }
    Shortcut { sequences: ["Shift+F10", "Menu"]; enabled: root.selectionMode; onActivated: root.dispatch("selection-actions") }
    Shortcut { sequence: "Ctrl+Z"; enabled: !root.textInputActive; onActivated: root.dispatch("undo") }
    Shortcut { sequence: "Ctrl+Shift+Z"; enabled: !root.textInputActive; onActivated: root.dispatch("redo") }
    Shortcut { sequence: "Ctrl+D"; enabled: !root.textInputActive; onActivated: root.dispatch("duplicate") }
    Shortcut { sequence: "Ctrl+A"; enabled: !root.textInputActive; onActivated: root.dispatch("select-all") }
    Shortcut { sequence: "Ctrl+2"; onActivated: root.dispatch("zoom-selection") }
    Shortcut { sequence: "Q"; enabled: !root.ocrActive && !root.textInputActive; onActivated: root.dispatch("selection-top-left") }
    Shortcut { sequence: "W"; enabled: !root.ocrActive && !root.textInputActive; onActivated: root.dispatch("selection-bottom-right") }
    Shortcut { sequence: "Ctrl+1"; onActivated: root.dispatch("zoom-fit") }
    Shortcut { sequence: "Ctrl+0"; onActivated: root.dispatch("zoom-100") }
    Shortcut { sequences: ["Ctrl++","Shift++"]; onActivated: root.dispatch("zoom-in") }
    Shortcut { sequences: ["Ctrl+-","Shift+-"]; onActivated: root.dispatch("zoom-out") }
}
