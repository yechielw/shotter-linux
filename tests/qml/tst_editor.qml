import QtQuick
import QtTest
import "../../qml"

Item {
    width: 800; height: 600
    AnnotationCanvas { id: canvas; source: controller.currentImage; zoom: .5 }
    TestCase {
        name: "Editor"
        when: windowShown
        function init() {
            fixture.loadFixture()
            canvas.clearAnnotations(); canvas.tool="select"; canvas.zoom=.5
            canvas.forceActiveFocus()
            tryCompare(canvas,"imageStatus",Image.Ready)
        }
        function rectangle() { return {type:"rect",x:40,y:40,w:100,h:80,width:4,color:"#ff0000",fill:true} }
        function exported() {
            fixture.clearClipboard()
            controller.exportItem(canvas,"copy")
            tryVerify(function() { return fixture.clipboardSize().width === 480 })
        }
        function test_exportNativeSizeWithoutHandles_data() {
            return [{tag:"half",scale:.5},{tag:"full",scale:1},{tag:"double",scale:2}]
        }
        function test_exportNativeSizeWithoutHandles(data) {
            canvas.zoom=data.scale
            canvas.pushAnnotation(rectangle())
            canvas.selection=Qt.rect(10,10,180,140)
            wait(50)
            exported()
            compare(fixture.clipboardSize().height,320)
            compare(fixture.clipboardPixel(80,80),"#ff0000")
            compare(fixture.clipboardPixel(10,10),"#ffffff")
            compare(fixture.clipboardPixel(32,32),"#ffffff")
            compare(fixture.clipboardPixel(479,319),"#0000ff")
        }
        function test_selectionExportNativeCoordinates() {
            canvas.pushAnnotation(rectangle()); wait(50)
            canvas.selection=Qt.rect(40,40,100,80)
            fixture.clearClipboard(); canvas.copySelection()
            tryVerify(function() { return fixture.clipboardSize().width === 100 })
            compare(fixture.clipboardSize().height,80)
            compare(fixture.clipboardPixel(30,30),"#ff0000")
        }
        function test_undoStyleMoveDelete() {
            canvas.pushAnnotation(rectangle())
            canvas.updateSelected({color:"#0000ff"})
            canvas.undo(); compare(canvas.annotations[0].color,"#ff0000")
            canvas.redo(); compare(canvas.annotations[0].color,"#0000ff")
            canvas.selectedIndex=0; canvas.nudge(10,0)
            compare(canvas.annotations[0].x,50)
            canvas.undo(); compare(canvas.annotations[0].x,40)
            canvas.selectedIndex=0; canvas.removeSelected()
            compare(canvas.annotations.length,0)
            canvas.undo(); compare(canvas.annotations.length,1)
        }
        function test_cropPreservesAnnotationsAndUndo() {
            canvas.pushAnnotation(rectangle())
            canvas.selection=Qt.rect(20,20,200,160); canvas.cropSelection()
            compare(controller.imageSize.width,200)
            compare(canvas.annotations[0].x,20)
            canvas.undo()
            compare(controller.imageSize.width,480)
            compare(canvas.annotations[0].x,40)
            canvas.redo()
            compare(controller.imageSize.width,200)
        }
        function test_resizePreservesAnnotations() {
            canvas.pushAnnotation(rectangle()); canvas.resizeDocument(240,160)
            compare(canvas.annotations[0].x,20); compare(canvas.annotations[0].w,50)
            canvas.undo(); compare(controller.imageSize.width,480); compare(canvas.annotations[0].w,100)
        }
        function test_objectResizeHandleAndUndo() {
            canvas.pushAnnotation(rectangle())
            const handle=findChild(canvas,"resizeHandle3")
            verify(handle)
            // Use the stationary canvas as the event target; the handle moves mid-drag.
            const start=handle.mapToItem(canvas,4,4)
            mouseDrag(canvas,start.x,start.y,20,10,Qt.LeftButton,Qt.NoModifier,20)
            compare(Math.round(canvas.annotations[0].w),140)
            compare(Math.round(canvas.annotations[0].h),100)
            canvas.undo(); compare(canvas.annotations[0].w,100)
        }
        function test_shiftConstrainsLine() {
            canvas.tool="arrow"; canvas.pressPoint=Qt.point(0,0)
            const p=canvas.constrainedPoint(Qt.point(100,10),Qt.ShiftModifier)
            compare(p.y,0)
        }
        function test_spotlightPreservesEarlierArtwork() {
            canvas.pushAnnotation(rectangle())
            canvas.pushAnnotation({type:"spotlight",x:20,y:20,w:160,h:140,darkness:.5})
            wait(50); exported()
            compare(fixture.clipboardPixel(80,80),"#ff0000")
            verify(fixture.clipboardPixel(300,200).r < .6)
        }
        function test_ellipseGeometry() {
            canvas.pushAnnotation({type:"ellipse",x:40,y:40,w:100,h:80,color:"#ff0000",width:4,fill:true})
            wait(50); exported()
            compare(fixture.clipboardPixel(90,80),"#ff0000")
            compare(fixture.clipboardPixel(145,80),"#ffffff")
        }
        function test_escapeClosesEditor() {
            verify(controller.editorVisible)
            keyClick(Qt.Key_Escape)
            compare(controller.editorVisible,false)
        }
    }
}
