import QtQuick
import "components"

// A sibling of the artwork, never part of its clean export surface.
Item {
    id: root
    property var words: []
    property real zoom: 1
    property int anchorWord: -1
    property int endWord: -1
    readonly property int firstWord: Math.min(anchorWord, endWord)
    readonly property int lastWord: Math.max(anchorWord, endWord)
    readonly property string selectedText: {
        if (firstWord < 0 || lastWord >= words.length) return ""
        let result = ""
        for (let i = firstWord; i <= lastWord; ++i) {
            if (i > firstWord) result += words[i].line === words[i-1].line ? " " : "\n"
            result += words[i].text
        }
        return result
    }
    signal copyRequested(string text)
    signal zoomRequested(real factor)
    signal panRequested(real dx, real dy)
    onWordsChanged: clearSelection()

    function clearSelection() { anchorWord = -1; endWord = -1 }
    function selectAll() { anchorWord = words.length ? 0 : -1; endWord = words.length - 1 }
    function copySelection() { if (selectedText.length) copyRequested(selectedText) }
    function wordAt(x, y, nearest) {
        x /= zoom; y /= zoom
        let best = -1, distance = Infinity
        for (let i = 0; i < words.length; ++i) {
            const w = words[i]
            const dx = Math.max(w.x - x, 0, x - w.x - w.width)
            const dy = Math.max(w.y - y, 0, y - w.y - w.height)
            if (!dx && !dy) return i
            // Prioritize the line under the pointer, then its nearest word.
            const d = dx * dx + dy * dy * 16
            if (d < distance) { distance = d; best = i }
        }
        return nearest ? best : -1
    }

    Repeater {
        model: root.words
        Rectangle {
            required property var modelData
            required property int index
            x: modelData.x * root.zoom - 1
            y: modelData.y * root.zoom - 1
            width: modelData.width * root.zoom + 2
            height: modelData.height * root.zoom + 2
            radius: 2
            color: root.firstWord >= 0 && index >= root.firstWord && index <= root.lastWord ? "#66378de5" : "#10378de5"
            border.color: root.firstWord >= 0 && index >= root.firstWord && index <= root.lastWord ? "#80378de5" : "#40378de5"
        }
    }
    MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        preventStealing: true
        cursorShape: Qt.IBeamCursor
        onPressed: mouse => {
            if (mouse.button === Qt.RightButton) { copyMenu.popup(); return }
            root.forceActiveFocus()
            const index = root.wordAt(mouse.x, mouse.y, false)
            if (!(mouse.modifiers & Qt.ShiftModifier) || root.anchorWord < 0) root.anchorWord = index
            root.endWord = index
        }
        onPositionChanged: mouse => {
            if ((pressedButtons & Qt.LeftButton) && root.anchorWord >= 0)
                root.endWord = root.wordAt(mouse.x, mouse.y, true)
        }
        onDoubleClicked: mouse => {
            const index = root.wordAt(mouse.x, mouse.y, false)
            if (index < 0) return
            let first = index, last = index
            while (first > 0 && root.words[first-1].line === root.words[index].line) --first
            while (last + 1 < root.words.length && root.words[last+1].line === root.words[index].line) ++last
            root.anchorWord = first; root.endWord = last
        }
        onWheel: wheel => {
            if (wheel.modifiers & Qt.ControlModifier) root.zoomRequested(wheel.angleDelta.y > 0 ? 1.1 : 1/1.1)
            else root.panRequested(wheel.pixelDelta.x || wheel.angleDelta.x / 2, wheel.pixelDelta.y || wheel.angleDelta.y / 2)
            wheel.accepted = true
        }
    }
    ShotterMenu {
        id: copyMenu
        ShotterMenuItem { text: "Copy Selected Text\tCtrl+C"; enabled: root.selectedText.length > 0; onTriggered: root.copySelection() }
        ShotterMenuItem { text: "Select All Text\tCtrl+A"; onTriggered: root.selectAll() }
    }
}
