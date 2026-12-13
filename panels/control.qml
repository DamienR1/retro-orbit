// Retro Orbit control center: opened by the Arch button on the bar (and SUPER+C), closed by a second
// press, Escape or a click outside. Every state comes from `control-center.sh state` (polled while open);
// every button runs `control-center.sh <action>`, so the panel holds no logic of its own.
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

ShellRoot {
    id: root
    readonly property string cc: Quickshell.env("HOME") + "/.config/retro-orbit/bin/control-center.sh"
    readonly property string rd: Quickshell.env("HOME") + "/.config/retro-orbit"
    property var st: ({ profs: [] })
    readonly property int radius: Theme.retro ? 0 : 14
    readonly property color face: Theme.retro ? Theme.deep : Theme.panel
    readonly property color ink: Theme.retro ? Theme.cream : Theme.ink

    function run(args) { runner.command = args; runner.running = true }
    function act(a) { run([root.cc].concat(a)); refresh.restart() }
    function close() { Qt.quit() }

    Process { id: runner; onExited: poll.running = true }
    Process {
        id: poll
        command: [root.cc, "state"]
        running: true
        stdout: StdioCollector { onStreamFinished: { try { root.st = JSON.parse(text) } catch (e) {} } }
    }
    Timer { interval: 2000; running: true; repeat: true; onTriggered: poll.running = true }
    Timer { id: refresh; interval: 400; onTriggered: poll.running = true }

    PanelWindow {
        id: win
        screen: Quickshell.screens.find(s => Hyprland.focusedMonitor && s.name === Hyprland.focusedMonitor.name) ?? Quickshell.screens[0]
        anchors { top: true; left: true }
        margins { top: 8; left: 8 }
        implicitWidth: 392
        implicitHeight: body.implicitHeight + 32
        color: "transparent"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.namespace: "retro-control-center"
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand

        HyprlandFocusGrab { windows: [win]; active: true; onCleared: root.close() }

        Rectangle {
            anchors.fill: parent
            radius: root.radius
            color: root.face
            border.color: Theme.retro ? Theme.accent : Theme.outline
            border.width: 2
            focus: true
            Keys.onEscapePressed: root.close()

            ColumnLayout {
                id: body
                anchors { left: parent.left; right: parent.right; top: parent.top; margins: 16 }
                spacing: 12

                // header: who and how long up, plus the four-stripe band (new age)
                RowLayout {
                    Layout.fillWidth: true
                    Text { text: "󰣇"; color: Theme.accent; font.family: Theme.font; font.pixelSize: 26 }
                    ColumnLayout {
                        spacing: 0
                        Text { text: (root.st.user || "") + "@" + (root.st.host || ""); color: root.ink; font.family: Theme.font; font.bold: true; font.pixelSize: 15 }
                        Text { text: "up " + (root.st.up || "—"); color: Theme.retro ? Theme.cool : Theme.muted; font.family: Theme.font; font.pixelSize: 12 }
                    }
                    Item { Layout.fillWidth: true }
                    Text {
                        text: "✕"; color: root.ink; font.pixelSize: 16
                        MouseArea { anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor; onClicked: root.close() }
                    }
                }
                Row {
                    visible: !Theme.retro
                    Layout.fillWidth: true
                    Repeater { model: Theme.stripe; Rectangle { width: (body.width) / 4; height: 5; color: modelData } }
                }

                // toggle tiles
                GridLayout {
                    Layout.fillWidth: true
                    columns: 3; rowSpacing: 8; columnSpacing: 8
                    Tile { icon: root.st.wifi ? "󰖩" : "󰖪"; label: "Wi-Fi"; sub: root.st.ssid || (root.st.eth ? "wired" : (root.st.wifi ? "on" : "off")); on: !!root.st.wifi; onClicked: root.act(["wifi"]) }
                    Tile { icon: "󰂯"; label: "Bluetooth"; sub: root.st.bt === null ? "none" : (root.st.bt ? "on" : "off"); on: !!root.st.bt; enabled: root.st.bt !== null; onClicked: root.act(["bt"]) }
                    Tile { icon: "󰂛"; label: "Silence"; sub: root.st.dnd ? "on" : "off"; on: !!root.st.dnd; onClicked: root.act(["dnd"]) }
                    Tile { icon: "󰖔"; label: "Night light"; sub: root.st.night ? "on" : "off"; on: !!root.st.night; onClicked: root.act(["night"]) }
                    Tile { icon: "󰊴"; label: "Game mode"; sub: root.st.game ? "on" : "off"; on: !!root.st.game; onClicked: root.act(["game"]) }
                    Tile { icon: "󰅶"; label: "Stay awake"; sub: root.st.idle ? "on" : "off"; on: !!root.st.idle; onClicked: root.act(["idle"]) }
                }

                // sliders
                Slide { icon: root.st.mute ? "󰝟" : "󰕾"; value: root.st.vol || 0; onIconClicked: root.act(["mute"]); onMoved: v => root.act(["vol", String(v)]) }
                Slide { visible: (root.st.bri ?? -1) >= 0; icon: "󰃟"; value: Math.max(0, root.st.bri ?? 0); onMoved: v => root.act(["bri", String(v)]) }

                // power profiles
                RowLayout {
                    visible: (root.st.profs || []).length > 0
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: root.st.profs || []
                        Rectangle {
                            required property string modelData
                            readonly property bool cur: root.st.prof === modelData
                            Layout.fillWidth: true; height: 34; radius: root.radius ? 10 : 0
                            color: cur ? Theme.accent : "transparent"
                            border.color: Theme.retro ? Theme.muted : Theme.outline; border.width: 2
                            Text {
                                anchors.centerIn: parent
                                text: (modelData === "power-saver" ? "󰌪 saver" : modelData === "performance" ? "󱐋 perform" : "󰗑 balanced")
                                color: parent.cur ? Theme.accentInk : root.ink; font.family: Theme.font; font.bold: true; font.pixelSize: 12
                            }
                            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: root.act(["profile", parent.modelData]) }
                        }
                    }
                }

                // shortcuts
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 6
                    Repeater {
                        model: [
                            { i: "󰍜", t: "Menu", c: [root.rd + "/bin/menu.sh"] },
                            { i: "󰏘", t: "Theme", c: [root.rd + "/retro-theme.sh"] },
                            { i: "󰸉", t: "Wallpaper", c: [root.rd + "/bin/wallpaper.sh", "pick"] },
                            { i: "󰕰", t: "Overview", c: [root.cc, "overview"] },
                            { i: "󰌾", t: "Lock", c: [root.rd + "/bin/retro-orbit", "system", "lock"] },
                            { i: "󰐥", t: "Power", c: [root.rd + "/bin/power-menu.sh"] }
                        ]
                        Rectangle {
                            required property var modelData
                            Layout.fillWidth: true; height: 50; radius: root.radius ? 10 : 0
                            color: ma.containsMouse ? Theme.accent2 : "transparent"
                            border.color: Theme.retro ? Theme.muted : Theme.outline; border.width: 2
                            Column {
                                anchors.centerIn: parent
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.i; color: root.ink; font.family: Theme.font; font.pixelSize: 18 }
                                Text { anchors.horizontalCenter: parent.horizontalCenter; text: modelData.t; color: root.ink; font.family: Theme.font; font.pixelSize: 9 }
                            }
                            MouseArea {
                                id: ma; anchors.fill: parent; hoverEnabled: true; cursorShape: Qt.PointingHandCursor
                                onClicked: { Quickshell.execDetached(parent.modelData.c); root.close() }
                            }
                        }
                    }
                }
            }
        }
    }

    component Tile: Rectangle {
        id: tile
        property string icon
        property string label
        property string sub
        property bool on: false
        signal clicked()
        Layout.fillWidth: true
        height: 64
        radius: root.radius ? 12 : 0
        opacity: enabled ? 1 : 0.45
        color: on ? Theme.accent : "transparent"
        border.color: Theme.retro ? Theme.muted : Theme.outline
        border.width: 2
        Column {
            anchors { left: parent.left; verticalCenter: parent.verticalCenter; leftMargin: 10 }
            spacing: 1
            Text { text: tile.icon; color: tile.on ? Theme.accentInk : root.ink; font.family: Theme.font; font.pixelSize: 18 }
            Text { text: tile.label; color: tile.on ? Theme.accentInk : root.ink; font.family: Theme.font; font.bold: true; font.pixelSize: 11 }
            Text { text: tile.sub; color: tile.on ? Theme.accentInk : (Theme.retro ? Theme.cool : Theme.muted); font.family: Theme.font; font.pixelSize: 10; elide: Text.ElideRight; width: tile.width - 16 }
        }
        MouseArea { anchors.fill: parent; enabled: tile.enabled; cursorShape: Qt.PointingHandCursor; onClicked: tile.clicked() }
    }

    component Slide: RowLayout {
        id: sl
        property string icon
        property int value: 0
        signal moved(int v)
        signal iconClicked()
        Layout.fillWidth: true
        spacing: 10
        Text {
            text: sl.icon; color: root.ink; font.family: Theme.font; font.pixelSize: 18
            MouseArea { anchors.fill: parent; cursorShape: Qt.PointingHandCursor; onClicked: sl.iconClicked() }
        }
        Rectangle {
            id: track
            Layout.fillWidth: true; height: 14; radius: root.radius ? 7 : 0
            color: "transparent"; border.color: Theme.retro ? Theme.muted : Theme.outline; border.width: 2
            property int shown: drag.pressed ? drag.live : sl.value
            Rectangle {
                x: 2; y: 2; height: parent.height - 4; radius: parent.radius ? 5 : 0
                width: Math.max(0, (parent.width - 4) * Math.min(100, track.shown) / 100)
                color: Theme.accent
            }
            MouseArea {
                id: drag
                property int live: 0
                anchors.fill: parent; anchors.margins: -6; cursorShape: Qt.PointingHandCursor
                function at(x) { return Math.round(Math.max(0, Math.min(100, (x - 6) / (track.width) * 100))) }
                onPressed: m => live = at(m.x)
                onPositionChanged: m => { if (pressed) live = at(m.x) }
                onReleased: sl.moved(live)
            }
        }
        Text { text: track.shown + "%"; color: root.ink; font.family: Theme.font; font.pixelSize: 12; Layout.preferredWidth: 38 }
    }
}
