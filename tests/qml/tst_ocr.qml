import QtQuick
import QtTest
import "../../qml"

Item {
    width: 600; height: 400
    OcrOverlay { id: overlay; width: 600; height: 400; onCopyRequested: text => controller.copyText(text) }
    TestCase {
        name: "OcrSelection"
        when: windowShown
        function init() {
            overlay.zoom = 1
            overlay.words = [
                {text:"Hello",x:20,y:20,width:60,height:20,line:"1"},
                {text:"world",x:90,y:20,width:60,height:20,line:"1"},
                {text:"שלום",x:90,y:60,width:60,height:20,line:"2"},
                {text:"עולם",x:20,y:60,width:60,height:20,line:"2"}]
            controller.copyText("unchanged")
        }
        function test_dragWordsAndLines_data() { return [{tag:"half",z:.5},{tag:"full",z:1},{tag:"double",z:2}] }
        function test_dragWordsAndLines(data) {
            overlay.zoom = data.z
            compare(overlay.selectedText, "")
            mouseDrag(overlay,30*data.z,30*data.z,70*data.z,0,Qt.LeftButton,Qt.NoModifier,20)
            compare(overlay.selectedText, "Hello world")
            compare(fixture.clipboardText(), "unchanged")
            overlay.copySelection()
            compare(fixture.clipboardText(), "Hello world")
            mouseClick(overlay,100*data.z,70*data.z,Qt.LeftButton,Qt.ShiftModifier)
            compare(overlay.selectedText, "Hello world\nשלום")
        }
        function test_rtlAndExplicitSelectAll() {
            mouseDrag(overlay,100,70,-70,0,Qt.LeftButton,Qt.NoModifier,20)
            compare(overlay.selectedText, "שלום עולם")
            overlay.selectAll()
            compare(overlay.selectedText, "Hello world\nשלום עולם")
            overlay.clearSelection()
            overlay.copySelection()
            compare(fixture.clipboardText(), "unchanged")
        }
        function test_newWordsClearSelection() {
            overlay.selectAll()
            overlay.words = []
            compare(overlay.selectedText, "")
        }
    }
}
