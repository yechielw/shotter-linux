import QtQuick
import QtTest
import "../../qml"

TestCase {
    name: "EditorWindow"
    when: windowShown
    Component { id: windowComponent; Main {} }
    Component { id: settingsComponent; SettingsWindow {} }
    SignalSpy { id: selectionPanSpy; signalName: "panRequested" }
    function test_selectionToolbarFits_data() { return test_compactToolbarWithoutMenuBar_data() }
    function test_selectionToolbarFits(data) {
        fixture.loadFixture()
        const editor=createTemporaryObject(windowComponent,null,{width:data.w,height:data.h})
        const canvas=findChild(editor,"editorCanvas")
        canvas.selection=Qt.rect(40,40,200,100)
        verify(editor.selectionMode)
        verify(findChild(editor,"selectionRecognitionButton").visible)
        wait(40)
        const row=findChild(editor,"editorToolbarRow")
        for (let child of row.children) {
            if (child.visible && child.width>0)
                verify(child.x>=0 && child.x+child.width<=row.width+1,"Selection toolbar exceeds window width")
        }
        editor.dispatch("tool-arrow")
        verify(!editor.selectionMode)
        editor.dispatch("tool-select")
        editor.dispatch("deselect")
        verify(!editor.selectionMode)
    }
    function test_selectThenExtract_data() {
        return [{tag:"half",zoom:.5},{tag:"full",zoom:1},{tag:"double",zoom:2}]
    }
    function test_selectThenExtract(data) {
        fixture.loadFixture()
        const editor=createTemporaryObject(windowComponent,null)
        editor.show(); editor.requestActivate()
        const canvas=findChild(editor,"editorCanvas")
        tryCompare(canvas,"imageStatus",Image.Ready)
        editor.zoomLevel=data.zoom
        // Drag a 200x100 image-pixel region; reverse direction at all zooms.
        mouseDrag(canvas,240*data.zoom,140*data.zoom,-200*data.zoom,-100*data.zoom,Qt.LeftButton,Qt.NoModifier,30)
        compare(Math.round(canvas.selection.x),40)
        compare(Math.round(canvas.selection.y),40)
        compare(Math.round(canvas.selection.width),200)
        compare(Math.round(canvas.selection.height),100)
        verify(editor.selectionMode)
        const menu=findChild(editor,"selectionMenu")
        const recognition=findChild(editor,"selectionRecognitionButton")
        mouseClick(recognition,15,15)
        tryCompare(menu,"opened",true)
        verify(fixture.saveReview(editor,"selection-review-"+data.tag+".png"))
        fixture.useRecognitionStubs(true)
        try {
            controller.copyText("unchanged")
            const textAction=findChild(editor,"selectionExtractText")
            mouseClick(textAction,50,15)
            tryVerify(function() { return controller.ocrWords.length === 2 })
            compare(controller.ocrWords[0].text,"input:200x100")
            compare(controller.ocrWords[0].x,50)
            compare(controller.ocrWords[0].y,52)
            compare(fixture.clipboardText(),"unchanged")
            verify(!menu.visible)
            editor.dispatch("dismiss-ocr")
            verify(editor.selectionMode)
            mouseClick(canvas,80*data.zoom,80*data.zoom,Qt.RightButton)
            tryCompare(menu,"opened",true)
            const qrAction=findChild(editor,"selectionExtractQr")
            mouseClick(qrAction,50,15)
            compare(fixture.clipboardText(),"qr-region:200x100")
            compare(canvas.selection.width,200)
            selectionPanSpy.target=canvas
            selectionPanSpy.clear()
            mouseDrag(canvas,80*data.zoom,80*data.zoom,20,10,Qt.RightButton,Qt.NoModifier,30)
            verify(selectionPanSpy.count>0)
            verify(!menu.opened)
            compare(canvas.selection.x,40)
            selectionPanSpy.target=null
            canvas.forceActiveFocus()
            fixture.pressKey(editor,Qt.Key_F10,Qt.ShiftModifier)
            tryCompare(menu,"opened",true)
            menu.close()
            mouseClick(findChild(editor,"selectionClearButton"),15,15)
            verify(!editor.selectionMode)
        } finally { fixture.useRecognitionStubs(false); controller.dismissOcr() }
    }
    function test_compactToolbarWithoutMenuBar_data() {
        return [{tag:"1080p",w:960,h:540},{tag:"reference",w:840,h:540},{tag:"laptop",w:683,h:384},
                {tag:"readout-breakpoint",w:660,h:400},{tag:"small",w:640,h:360},{tag:"narrow-breakpoint",w:600,h:400},
                {tag:"portrait",w:540,h:960},{tag:"minimum",w:320,h:200}]
    }
    function test_compactToolbarWithoutMenuBar(data) {
        fixture.loadFixture()
        const editor=createTemporaryObject(windowComponent,null,{width:data.w,height:data.h})
        verify(editor)
        compare(editor.menuBar,null)
        verify((editor.flags & Qt.FramelessWindowHint) !== 0)
        const toolbar=findChild(editor,"editorToolbar")
        compare(toolbar.height,52)
        verify(findChild(editor,"extractTextAction"))
        verify(findChild(editor,"extractQrAction"))
        wait(40)
        if (data.w >= 660) {
            verify(findChild(editor,"colorReadout").visible)
            verify(findChild(editor,"imageSizeReadout").visible)
            verify(findChild(editor,"zoomReadout").visible)
        }
        const row=findChild(editor,"editorToolbarRow")
        for (let child of row.children) {
            if(child.visible && child.width>0) {
                verify(child.x>=0)
                verify(child.x+child.width<=row.width+1,"Toolbar control exceeds window width")
            }
        }
    }
    function test_settingsRemainCompact() {
        const settings=createTemporaryObject(settingsComponent,null,{visible:true,tab:3})
        verify(settings)
        compare(settings.width,640)
        verify(settings.maximumWidth <= 680)
        verify(settings.maximumHeight <= 560)
        controller.ocrLanguages = ["eng","heb"]
        const languages=findChild(settings,"ocrLanguageButton")
        verify(languages)
        verify(languages.text.indexOf("English") >= 0)
        verify(languages.text.indexOf("Hebrew") >= 0)
        wait(80)
        verify(fixture.saveReview(settings,"settings-review.png"))
        controller.ocrLanguages = ["eng"]
        const popup=findChild(settings,"ocrLanguagePopup")
        fixture.recognizeFixture(popup)
        tryCompare(popup,"opened",true)
        compare(controller.availableOcrLanguages.length,2)
        tryVerify(function() { return findChild(popup.contentItem,"ocrLanguage-heb") !== null })
        const hebrew=findChild(popup.contentItem,"ocrLanguage-heb")
        verify(hebrew)
        mouseClick(hebrew,8,13)
        compare(controller.ocrLanguages.length,2)
        verify(controller.ocrLanguages.indexOf("heb") >= 0)
        const english=findChild(popup.contentItem,"ocrLanguage-eng")
        mouseClick(english,8,13)
        compare(controller.ocrLanguages.length,1)
        compare(controller.ocrLanguages[0],"heb")
        verify(!hebrew.enabled)
        popup.close()
        controller.ocrLanguages = ["eng"]
    }
    function test_ocrShortcutsAndCleanExport() {
        fixture.loadFixture()
        const editor=createTemporaryObject(windowComponent,null)
        editor.show(); editor.requestActivate()
        const canvas=findChild(editor,"editorCanvas")
        const overlay=findChild(editor,"ocrOverlay")
        tryCompare(canvas,"imageStatus",Image.Ready)
        controller.copyText("unchanged")
        fixture.recognizeFixture()
        tryVerify(function() { return controller.ocrWords.length === 2 })
        verify(editor.ocrActive)
        compare(fixture.clipboardText(),"unchanged")
        overlay.forceActiveFocus()
        tryCompare(editor,"active",true)
        tryCompare(overlay,"activeFocus",true)
        fixture.pressKey(editor,Qt.Key_A,Qt.ControlModifier)
        verify(overlay.selectedText.length > 0)
        fixture.pressKey(editor,Qt.Key_C,Qt.ControlModifier)
        compare(fixture.clipboardText(),overlay.selectedText)
        fixture.pressKey(editor,Qt.Key_D)
        compare(editor.activeTool,"select")
        controller.exportItem(canvas,"copy")
        tryVerify(function() { return fixture.clipboardSize().width === 480 })
        compare(fixture.clipboardPixel(15,15),"#ffffff")
        editor.dispatch("dismiss-ocr")
        verify(!editor.ocrActive)
        verify(canvas.enabled)
    }
    function test_editorActionsAndEscape() {
        fixture.loadFixture()
        const editor=createTemporaryObject(windowComponent,null)
        verify(editor)
        editor.show(); editor.requestActivate()
        const canvas=findChild(editor,"editorCanvas")
        verify(canvas)
        tryCompare(canvas,"imageStatus",Image.Ready)
        editor.dispatch("tool-rect"); compare(editor.activeTool,"rect")
        editor.dispatch("select-all"); compare(canvas.selection.width,480)
        editor.dispatch("zoom-selection"); verify(editor.zoomLevel>0)
        canvas.forceActiveFocus()
        tryCompare(editor,"active",true)
        tryCompare(canvas,"activeFocus",true)
        fixture.pressKey(editor,Qt.Key_A); compare(editor.activeTool,"arrow")
        fixture.pressKey(editor,Qt.Key_D); compare(editor.activeTool,"freehand")
        fixture.pressKey(editor,Qt.Key_O); compare(editor.activeTool,"ellipse")
        editor.dispatch("deselect")
        fixture.pressKey(editor,Qt.Key_C); compare(editor.activeTool,"counter")
        canvas.pushAnnotation({type:"arrow",x1:60,y1:60,x2:240,y2:160,color:"#ff0c01",width:4})
        wait(80)
        verify(fixture.saveReview(editor))
        editor.dispatch("resize")
        fixture.pressKey(editor,Qt.Key_Escape)
        tryCompare(controller,"editorVisible",false)
        editor.destroy()
    }
}
