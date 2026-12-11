import QtQuick
import QtQuick.Layouts
import "ascii.js" as A

// Proxmox cluster: quorum, one row per node (CPU / RAM bars, guests), totals, last backup
Card {
    id: root
    cardWidth: 420
    property var p: ({})
    readonly property bool ready: !!p.nodes

    function gib(b) { return Math.round(b / 1073741824) }
    function uptime(s) {
        const d = Math.floor(s / 86400), h = Math.floor(s % 86400 / 3600);
        return d > 0 ? d + "d " + h + "h" : h + "h " + Math.floor(s % 3600 / 60) + "m";
    }
    function backupText(b) {
        if (!b) return "—";
        const t = new Date(b.start * 1000);
        return (b.ok ? "OK · " : "FAILED · ") + Qt.formatTime(t, "HH:mm");
    }

    component Bar: Rectangle {
        property real pct: 0
        property color fill: Theme.accent
        Layout.fillWidth: true
        implicitHeight: 10; radius: Theme.retro ? 0 : 5
        color: Qt.alpha(Theme.ink, 0.15)
        Rectangle { width: parent.width * Math.max(0, Math.min(100, parent.pct)) / 100; height: parent.height; radius: Theme.retro ? 0 : 5; color: parent.fill }
    }

    RowLayout {
        Layout.fillWidth: true
        Txt { text: root.ready ? root.p.name.toUpperCase() : "CLUSTER"; font.pixelSize: 14; font.weight: Font.ExtraBold; font.letterSpacing: 1.6; Layout.fillWidth: true }
        Pill {
            visible: root.ready
            text: (root.p.quorate ? "QUORATE · " : "NO QUORUM · ") + root.p.online + "/" + root.p.total + " NODES"
            color: root.p.quorate && root.p.online === root.p.total ? Theme.deep : Theme.warn
        }
    }

    Txt {
        visible: !root.ready
        Layout.fillWidth: true
        wrapMode: Text.WordWrap
        font.pixelSize: 13
        text: root.p.error ? root.p.error
            : root.p.configured === false ? "Link a node: put user@host of a Proxmox node in ~/.config/retro-orbit/proxmox.host (ssh key login)"
            : "Contacting cluster…"
    }

    Repeater {
        model: root.ready ? root.p.nodes : []
        delegate: Rectangle {
            required property var modelData
            required property int index
            readonly property var n: modelData
            readonly property bool lit: index === 0
            Layout.fillWidth: true
            implicitHeight: rows.implicitHeight + 20
            radius: Theme.retro ? 0 : 16
            color: lit ? Theme.accent2 : "transparent"
            border.width: Theme.retro ? 1 : 3
            border.color: Theme.outline
            ColumnLayout {
                id: rows
                x: 14; y: 10; width: parent.width - 28
                spacing: 6
                RowLayout {
                    Layout.fillWidth: true
                    spacing: 8
                    Rectangle { implicitWidth: 12; implicitHeight: 12; radius: Theme.retro ? 0 : 6; color: n.online ? "#3E8E5A" : Theme.warn; border.width: Theme.retro ? 1 : 2; border.color: Theme.outline }
                    Txt { text: n.name; font.pixelSize: 16; font.weight: Font.ExtraBold }
                    Txt { text: n.model; font.pixelSize: 12; color: lit ? Theme.ink : Theme.muted; Layout.fillWidth: true }
                    Txt { text: n.online ? "up " + root.uptime(n.uptime) : "OFFLINE"; font.pixelSize: 12; font.weight: Font.ExtraBold }
                }
                GridLayout {
                    Layout.fillWidth: true
                    visible: n.online
                    columns: 3; columnSpacing: 10; rowSpacing: 6
                    Label { text: "CPU"; color: Theme.ink; Layout.preferredWidth: 34 }
                    Bar { pct: n.cpu; fill: n.cpu >= 85 ? Theme.warn : Theme.accent }
                    Txt { text: n.cpu + "%"; font.pixelSize: 12; font.weight: Font.ExtraBold; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 70 }
                    Label { text: "RAM"; color: Theme.ink; Layout.preferredWidth: 34 }
                    Bar { pct: n.maxmem ? 100 * n.mem / n.maxmem : 0; fill: Theme.cool }
                    Txt { text: root.gib(n.mem) + "/" + root.gib(n.maxmem) + "G"; font.pixelSize: 12; font.weight: Font.ExtraBold; horizontalAlignment: Text.AlignRight; Layout.preferredWidth: 70 }
                }
                Txt {
                    text: n.running + " running" + (n.stopped ? " · " + n.stopped + " stopped" : "")
                    font.pixelSize: 12; color: lit ? Theme.ink : Theme.muted
                }
            }
        }
    }

    Stripe { visible: root.ready }

    RowLayout {
        visible: root.ready
        Layout.fillWidth: true
        spacing: 10
        Tile { label: "LXC"; value: root.ready ? root.p.guestsRunning + " / " + root.p.guests : "" }
        Tile { label: "STORAGE"; value: root.ready && root.p.pool ? root.p.pool.pct + "%" : "—" }
        Tile { label: "BACKUP"; value: root.ready ? root.backupText(root.p.backup) : ""; lit: root.ready && !!root.p.backup && !root.p.backup.ok }
    }
    // retro face: one block per node with ■ cpu / ram meters, guests / disk / backup line
    frame: Theme.accent2
    badge: !ready ? "" : p.quorate ? "QUORUM OK · " + p.online + "/" + p.total : "NO QUORUM"
    badgeFg: Theme.panel
    badgeBg: ready && p.quorate && p.online === p.total ? Theme.accent2 : Theme.warn
    retro: Component {
        ColumnLayout {
            spacing: 8
            Mono {
                visible: !root.ready
                Layout.fillWidth: true; Layout.maximumWidth: 336; wrapMode: Text.Wrap
                text: A.c(root.tc.m, root.p.error ? root.p.error
                    : root.p.configured === false ? "link a node: put user@host of a Proxmox node in ~/.config/retro-orbit/proxmox.host (ssh key login)"
                    : "contacting cluster…")
            }
            Repeater {
                model: root.ready ? root.p.nodes : []
                Mono {
                    required property var modelData
                    readonly property var n: modelData
                    text: {
                        const t = root.tc, pct = v => A.esc(A.left(Math.round(v) + "%", 4));
                        const head = A.c(n.online ? t.y : t.r, "●") + " " + A.c(t.f, A.fit(n.name, 9), true)
                            + (n.online ? A.c(t.k, "up") + " " + A.esc(A.fit(root.uptime(n.uptime), 9)) + A.c(t.k, "run") + " " + n.running
                                          + (n.stopped ? A.c(t.m, " · " + n.stopped + " off") : "")
                                        : A.c(t.r, "OFFLINE"));
                        if (!n.online) return head;
                        const mem = n.maxmem ? 100 * n.mem / n.maxmem : 0;
                        return A.lines([head, A.esc("  ") + A.c(t.k, "cpu") + " " + A.meter(n.cpu, 10, t) + " " + pct(n.cpu)
                            + A.esc("  ") + A.c(t.k, "ram") + " " + A.meter(mem, 10, t) + " " + pct(mem)]);
                    }
                }
            }
            Mono {
                visible: root.ready
                text: {
                    if (!root.ready) return "";
                    const t = root.tc, b = root.p.backup, bar = " " + A.c(t.m, "│") + " ";
                    return A.lines([A.rule(t), A.c(t.k, "guests") + " " + root.p.guestsRunning + "/" + root.p.guests
                        + bar + A.c(t.k, "disk") + " " + (root.p.pool ? root.p.pool.pct + "%" : "—")
                        + bar + A.c(t.k, "backup") + " " + (b ? A.c(b.ok ? t.y : t.r, b.ok ? "OK" : "FAIL") + " " + Qt.formatTime(new Date(b.start * 1000), "HH:mm") : "—")]);
                }
            }
        }
    }
}
