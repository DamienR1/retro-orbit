// Retro Orbit workspace overview (SUPER+A, or Overview in the control center): every workspace in use plus
// the next empty one, drawn to scale with a picture of each window. Click a window to go to it, click a
// workspace to switch there; Escape, a click on the dim background or SUPER+A again closes it.
import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick

ShellRoot {
    id: root
    readonly property var mon: Hyprland.focusedMonitor
    readonly property real f: 0.2   // workspace boxes at a fifth of the screen size
    readonly property int radius: Theme.retro ? 0 : 12
    readonly property var spaces: {
        const ids = Hyprland.workspaces.values.filter(w => w.id > 0).map(w => w.id).sort((a, b) => a - b)
        const next = ids.length ? ids[ids.length - 1] + 1 : 1
        return ids.concat([next])
    }
    function go(req) { Hyprland.dispatch(req); Qt.quit() }
    Component.onCompleted: Hyprland.refreshToplevels()

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => root.mon && s.name === root.mon.name) ?? Quickshell.screens[0]
        anchors { top: true; bottom: true; left: true; right: true }
        exclusionMode: ExclusionMode.Ignore
        color: Qt.alpha(Theme.deep, 0.93)
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "retro-overview"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive

        MouseArea { anchors.fill: parent; onClicked: Qt.quit() }
        Item { anchors.fill: parent; focus: true; Keys.onEscapePressed: Qt.quit() }

        Text {
            anchors { top: parent.top; horizontalCenter: parent.horizontalCenter; topMargin: 40 }
            text: Theme.retro ? "┤ workspaces ├" : "WORKSPACES"
            color: Theme.cream; font.family: Theme.font; font.bold: true; font.pixelSize: 20; font.letterSpacing: 3
        }

        Flow {
            id: flow
            anchors.centerIn: parent
            width: Math.min(parent.width - 80, 4 * (box.w + spacing))
            spacing: 24
            QtObject { id: box; readonly property int w: (root.mon ? root.mon.width / root.mon.scale : 1920) * root.f; readonly property int h: (root.mon ? root.mon.height / root.mon.scale : 1080) * root.f }

            Repeater {
                model: root.spaces
                Column {
                    required property int modelData
                    readonly property var ws: Hyprland.workspaces.values.find(w => w.id === modelData) ?? null
                    readonly property bool current: root.mon && root.mon.activeWorkspace && root.mon.activeWorkspace.id === modelData
                    spacing: 6
                    Rectangle {
                        width: box.w; height: box.h; radius: root.radius; clip: true
                        color: Qt.alpha(Theme.cream, 0.08)
                        border.color: parent.current ? Theme.accent : Qt.alpha(Theme.cream, 0.4)
                        border.width: parent.current ? 3 : 2
                        MouseArea { anchors.fill: parent; onClicked: root.go(`hl.dsp.focus({ workspace = ${modelData} })`) }

                        Repeater {
                            model: parent.parent.ws ? parent.parent.ws.toplevels.values : []
                            Rectangle {
                                required property var modelData
                                readonly property var ipc: modelData.lastIpcObject || ({})
                                readonly property var at: ipc.at || [0, 0]
                                readonly property var sz: ipc.size || [200, 150]
                                x: (at[0] - (root.mon ? root.mon.x : 0)) * root.f
                                y: (at[1] - (root.mon ? root.mon.y : 0)) * root.f
                                width: Math.max(24, sz[0] * root.f); height: Math.max(18, sz[1] * root.f)
                                radius: root.radius ? 6 : 0
                                color: Theme.deep
                                border.color: hov.containsMouse ? Theme.accent2 : Theme.accent; border.width: 2
                                clip: true
                                ScreencopyView {
                                    anchors.fill: parent; anchors.margins: 2
                                    captureSource: modelData.wayland ?? null
                                    live: false
                                }
                                Rectangle {
                                    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
                                    height: 16; color: Qt.alpha(Theme.deep, 0.8)
                                    Text { anchors.centerIn: parent; width: parent.width - 6; text: parent.parent.ipc.class || modelData.title || ""; color: Theme.cream; font.family: Theme.font; font.pixelSize: 9; elide: Text.ElideRight; horizontalAlignment: Text.AlignHCenter }
                                }
                                MouseArea {
                                    id: hov; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                    onClicked: root.go(`hl.dsp.focus({ window = "address:0x${String(parent.modelData.address).replace(/^0x/, "")}" })`)
                                }
                            }
                        }
                    }
                    Text {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: (parent.current ? "● " : "") + modelData + (parent.ws ? "" : "  (empty)")
                        color: parent.current ? Theme.accent : Theme.cream; font.family: Theme.font; font.bold: true; font.pixelSize: 13
                    }
                }
            }
        }
    }
}
