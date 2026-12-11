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

    // the sticker face: fills the grid-sized frame (retro: a square btop box, a little below the top
    // so its title can sit on the top edge)
    Rectangle {
        id: face
        anchors.fill: parent
        anchors.topMargin: Theme.retro ? 8 : 0
        radius: Theme.retro ? 0 : 26 * win.cardScale
        color: Theme.panel
        border.width: Theme.retro ? 1 : 4
        border.color: Theme.retro ? (win.cardItem && win.cardItem.useRetro ? win.cardItem.frame : Theme.cream) : Theme.outline
    }
    readonly property var cardItem: holder.children.length ? holder.children[0] : null
    // retro: the card's status tag sits on the top edge, right end (btop style)
    Rectangle {
        visible: Theme.retro && !!win.cardItem && !!win.cardItem.badge
        anchors.right: parent.right; anchors.rightMargin: 12
        y: face.y - height / 2
        width: badgeText.implicitWidth + 8; height: badgeText.implicitHeight
        color: win.cardItem ? win.cardItem.badgeBg : Theme.panel
        Txt { id: badgeText; x: 4; font.pixelSize: 13; color: win.cardItem ? win.cardItem.badgeFg : Theme.cool; text: win.cardItem ? win.cardItem.badge : "" }
    }
    readonly property var titles: ({ orbit: "¹orbit tracker", proxmox: "²proxmox", clock: "³mission clock", calendar: "⁴calendar",
                                     hermes: "⁵hermes", weather: "⁶weather", telemetry: "⁷telemetry" })
    Rectangle {
        visible: Theme.retro && !!win.titles[win.key]
        x: 12; y: face.y - height / 2
        width: title.implicitWidth + 8; height: title.implicitHeight
        color: Theme.panel
        Txt { id: title; x: 4; font.pixelSize: 13; color: Theme.cream; textFormat: Text.StyledText
              text: { const t = win.titles[win.key] || ""; return "<font color='" + Theme.accent + "'>" + t[0] + "</font>" + t.slice(1); } }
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
        radius: Theme.retro ? 0 : 26 * win.cardScale
        color: "transparent"
        border.width: 3
        border.color: Theme.accent
        Rectangle {
            anchors { left: parent.left; bottom: parent.bottom; margins: 10 }
            width: readout.implicitWidth + 16; height: 22; radius: 11
            color: Theme.accent
            Txt { id: readout; anchors.centerIn: parent; font.pixelSize: 11; color: Theme.accentInk
                  text: win.margins.left + "," + win.margins.top + " · " + Math.round(win.cardScale * 100) + "%" }
        }
        // resize grip: Super + left-drag it (easier than right-drag on a touchpad)
        Rectangle {
            anchors { right: parent.right; bottom: parent.bottom; margins: 6 }
            width: win.gripSize; height: win.gripSize; radius: win.gripSize / 2
            color: Theme.accent
            border.width: 3; border.color: Theme.outline
            Canvas {
                anchors.fill: parent
                onPaint: {
                    const ctx = getContext("2d"), w = width;
                    ctx.reset(); ctx.strokeStyle = Theme.accentInk; ctx.lineWidth = 2.5; ctx.lineCap = "round";
                    for (const k of [0.3, 0.5]) { ctx.beginPath(); ctx.moveTo(w * (1 - k) - 2, w - 9); ctx.lineTo(w - 9, w * (1 - k) - 2); ctx.stroke(); }
                }
            }
        }
    }

    readonly property int gripSize: 34

    MouseArea {
        anchors.fill: parent
        enabled: win.editing
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        hoverEnabled: win.editing
        readonly property bool overGrip: mouseX > width - win.gripSize - 14 && mouseY > height - win.gripSize - 14
        cursorShape: !win.editing ? Qt.ArrowCursor : (resizing || pressedButtons & Qt.RightButton || (!pressed && overGrip)) ? Qt.SizeFDiagCursor
                   : pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
        property real grabX
        property real grabY
        property real startScale
        property bool resizing: false
        onPressed: e => { grabX = e.x; grabY = e.y; startScale = win.cardScale; resizing = e.button === Qt.LeftButton && e.x > width - win.gripSize - 14 && e.y > height - win.gripSize - 14 }
        onPositionChanged: e => {
            if (!pressed) return;
            if (resizing) {
                // origin stays put: the grip follows the pointer, so scale by how far it is from the corner
                const s = startScale * (e.x / Math.max(1, grabX) + e.y / Math.max(1, grabY)) / 2;
                win.cardScale = win.clamp(Math.round(s * 20) / 20, 0.6, 1.6);
            } else if (pressedButtons & Qt.RightButton) {
                // origin stays put, so pointer travel is a clean scale delta
                const s = startScale + ((e.x - grabX) + (e.y - grabY)) / 800;
                win.cardScale = win.clamp(Math.round(s * 20) / 20, 0.6, 1.6);
            } else {
                // the window moves under the pointer: margin + local offset is the pointer's screen spot
                win.posX = win.clamp(win.snap(win.margins.left + e.x - grabX), 0, win.maxX);
                win.posY = win.clamp(win.snap(win.margins.top + e.y - grabY), 0, win.maxY);
            }
        }
        onReleased: { resizing = false; win.save() }
    }
}
