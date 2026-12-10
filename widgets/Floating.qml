import Quickshell
import Quickshell.Wayland
import QtQuick

// One widget in its own layer window. While edit mode is on (hold Super):
// left-drag moves it, snapping to the grid; right-drag scales it (60–160%, 5% steps).
// The frame is rounded up to whole grid squares at every scale, so all four edges sit on
// grid lines. Position and scale are saved per widget and clamped to the screen.
PanelWindow {
    id: win
    required property var layout      // the JsonAdapter holding saved spots
    required property string key      // "clock", "weather", "calendar"
    required property int defaultX
    required property int defaultY
    property bool editing: false
    property int grid: 24
    default property alias card: holder.data

    readonly property var saved: layout[key] || null
    property real cardScale: saved && saved.s ? saved.s : 1
    property int posX: snap(saved ? saved.x : defaultX)
    property int posY: snap(saved ? saved.y : defaultY)
    readonly property int maxX: Math.max(0, (screen ? screen.width : 1920) - implicitWidth)
    readonly property int maxY: Math.max(0, (screen ? screen.height : 1080) - implicitHeight)

    function snap(v) { return Math.round(v / grid) * grid }
    function clamp(v, lo, hi) { return Math.min(Math.max(v, lo), hi) }
    function save() { layout[key] = { x: posX, y: posY, s: cardScale } }

    anchors { top: true; left: true }
    margins { left: clamp(posX, 0, maxX); top: clamp(posY, 0, maxY) }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Bottom
    WlrLayershell.namespace: "retro-widgets"
    color: "transparent"
    implicitWidth: Math.max(grid, Math.ceil(holder.childrenRect.width * cardScale / grid) * grid)
    implicitHeight: Math.max(grid, Math.ceil(holder.childrenRect.height * cardScale / grid) * grid)

    // the sticker face: fills the grid-sized frame
    Rectangle {
        anchors.fill: parent
        radius: 26 * win.cardScale
        color: Theme.panel
        border.width: 4
        border.color: Theme.outline
    }

    Item {
        id: holder
        width: childrenRect.width; height: childrenRect.height
        scale: win.cardScale
        transformOrigin: Item.TopLeft
    }

    // edit mode: accent outline and a readout of where it sits
    Rectangle {
        visible: win.editing
        anchors.fill: parent
        radius: 26 * win.cardScale
        color: "transparent"
        border.width: 3
        border.color: Theme.accent
        Rectangle {
            anchors { right: parent.right; bottom: parent.bottom; margins: 10 }
            width: readout.implicitWidth + 16; height: 22; radius: 11
            color: Theme.accent
            Txt { id: readout; anchors.centerIn: parent; font.pixelSize: 11; color: Theme.accentInk
                  text: win.margins.left + "," + win.margins.top + " · " + Math.round(win.cardScale * 100) + "%" }
        }
    }

    MouseArea {
        anchors.fill: parent
        enabled: win.editing
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: !win.editing ? Qt.ArrowCursor : pressedButtons & Qt.RightButton ? Qt.SizeFDiagCursor
                   : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real grabX
        property real grabY
        property real startScale
        onPressed: e => { grabX = e.x; grabY = e.y; startScale = win.cardScale }
        onPositionChanged: e => {
            if (!pressed) return;
            if (pressedButtons & Qt.RightButton) {
                // origin stays put, so pointer travel is a clean scale delta
                const s = startScale + ((e.x - grabX) + (e.y - grabY)) / 800;
                win.cardScale = win.clamp(Math.round(s * 20) / 20, 0.6, 1.6);
            } else {
                // the window moves under the pointer: margin + local offset is the pointer's screen spot
                win.posX = win.clamp(win.snap(win.margins.left + e.x - grabX), 0, win.maxX);
                win.posY = win.clamp(win.snap(win.margins.top + e.y - grabY), 0, win.maxY);
            }
        }
        onReleased: win.save()
    }
}
