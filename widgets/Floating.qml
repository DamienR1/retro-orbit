import Quickshell
import Quickshell.Wayland
import QtQuick

// One widget in its own layer window. Drag the card (anywhere but a button) to move it;
// the spot is saved per widget and clamped to the screen.
PanelWindow {
    id: win
    required property var layout      // the JsonAdapter holding saved positions
    required property string key      // "clock", "weather", "calendar"
    required property int defaultX
    required property int defaultY
    default property alias card: holder.data

    readonly property var saved: layout[key] || null
    readonly property int maxX: Math.max(0, (screen ? screen.width : 1920) - implicitWidth)
    readonly property int maxY: Math.max(0, (screen ? screen.height : 1080) - implicitHeight)
    property int posX: saved ? saved.x : defaultX
    property int posY: saved ? saved.y : defaultY

    anchors { top: true; left: true }
    margins { left: Math.min(Math.max(0, posX), maxX); top: Math.min(Math.max(0, posY), maxY) }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "retro-widgets"
    color: "transparent"
    implicitWidth: holder.childrenRect.width
    implicitHeight: holder.childrenRect.height

    MouseArea {
        anchors.fill: parent
        cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real grabX
        property real grabY
        // the window moves under the pointer, so the offset from the grab point is the step
        onPressed: e => { grabX = e.x; grabY = e.y }
        onPositionChanged: e => {
            if (!pressed) return;
            win.posX = Math.min(Math.max(0, win.margins.left + e.x - grabX), win.maxX);
            win.posY = Math.min(Math.max(0, win.margins.top + e.y - grabY), win.maxY);
        }
        onReleased: win.layout[win.key] = { x: win.posX, y: win.posY }
    }
    Item { id: holder; anchors.fill: parent }
}
