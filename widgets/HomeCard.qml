import QtQuick
import QtQuick.Layouts
import "ascii.js" as A

// Home Assistant: the devices picked in orbit-setup home, then lights on, doors open and low batteries.
// Clicking a light, switch or fan toggles it.
Card {
    id: root
    property var h: ({})
    property string busy: ""            // entity being switched right now
    signal toggled(string id)
    readonly property bool ready: !!h.rows
    readonly property string note: h.error ? h.error
        : h.configured === false ? "Not connected · menu → Setup → Retro Orbit"
        : !ready ? "Contacting Home Assistant…"
        : h.rows.length ? "" : "No devices picked · menu → Setup → Retro Orbit"

    RowLayout {
        Layout.fillWidth: true
        Txt { text: "HOME"; font.pixelSize: 14; font.weight: Font.ExtraBold; font.letterSpacing: 1.6; Layout.fillWidth: true }
        Pill {
            visible: root.ready
            text: root.ready ? root.h.lightsOn + (root.h.lightsOn === 1 ? " LIGHT ON" : " LIGHTS ON") : ""
        }
    }
    Txt { visible: !!root.note; text: root.note; textFormat: Text.PlainText; Layout.fillWidth: true; wrapMode: Text.WordWrap; font.pixelSize: 13 }

    Repeater {
        model: root.ready ? root.h.rows : []
        delegate: Rectangle {
            id: row
            required property var modelData
            Layout.fillWidth: true
            implicitHeight: 32
            radius: Theme.retro ? 0 : 12
            color: modelData.on ? Theme.accent2 : "transparent"
            border.width: modelData.toggle ? (Theme.retro ? 1 : 2) : 0
            border.color: Theme.outline
            opacity: root.busy === modelData.id ? 0.5 : 1
            RowLayout {
                anchors { fill: parent; leftMargin: 12; rightMargin: 12 }
                spacing: 8
                Txt { text: row.modelData.name; textFormat: Text.PlainText; Layout.fillWidth: true }
                Txt { text: row.modelData.value; textFormat: Text.PlainText; font.pixelSize: 13; font.weight: Font.ExtraBold; color: row.modelData.ok ? Theme.ink : Theme.warn }
            }
            MouseArea {
                anchors.fill: parent
                enabled: row.modelData.toggle && row.modelData.ok
                cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                onClicked: root.toggled(row.modelData.id)
            }
        }
    }

    Stripe { visible: root.ready }
    RowLayout {
        visible: root.ready
        Layout.fillWidth: true
        spacing: 10
        Tile { label: "LIGHTS"; value: root.ready ? root.h.lightsOn + " / " + root.h.lights : "" }
        Tile { label: "OPEN"; value: root.ready ? (root.h.open || "none") + "" : ""; lit: root.ready && root.h.open > 0 }
        Tile { label: "LOW BATT"; value: root.ready ? (root.h.lowBattery || "none") + "" : ""; lit: root.ready && root.h.lowBattery > 0 }
    }

    // retro face: ● name value per device, then one line of totals
    badge: ready ? h.lightsOn + " ON" : h.error ? "OFFLINE" : ""
    badgeFg: Theme.panel
    badgeBg: ready ? Theme.accent2 : Theme.warn
    retro: Component {
        ColumnLayout {
            spacing: 0
            Mono {
                visible: !!root.note
                Layout.fillWidth: true; Layout.maximumWidth: 224; wrapMode: Text.Wrap
                text: A.c(root.tc.m, root.note.toLowerCase())
            }
            Repeater {
                model: root.ready ? root.h.rows : []
                Mono {
                    id: line
                    required property var modelData
                    opacity: root.busy === modelData.id ? 0.5 : 1
                    text: {
                        const t = root.tc, d = modelData;
                        return A.c(!d.ok ? t.r : d.on ? t.y : t.m, d.toggle ? (d.on ? "●" : "○") : "·") + " "
                            + A.c(t.f, A.fit(d.name, 17)) + A.c(!d.ok ? t.r : d.on ? t.y : t.k, A.left(A.fit(d.value, Math.min(9, d.value.length)), 9));
                    }
                    MouseArea {
                        anchors.fill: parent
                        enabled: line.modelData.toggle && line.modelData.ok
                        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
                        onClicked: root.toggled(line.modelData.id)
                    }
                }
            }
            Mono {
                visible: root.ready
                text: {
                    if (!root.ready) return "";
                    const t = root.tc, n = v => A.c(v > 0 ? t.o : t.f, v);
                    return A.lines([A.rule(t), A.c(t.k, "open") + " " + n(root.h.open) + " " + A.c(t.m, "│") + " "
                        + A.c(t.k, "low batt") + " " + n(root.h.lowBattery)]);
                }
            }
        }
    }
}
