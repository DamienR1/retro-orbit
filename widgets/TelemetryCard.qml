import QtQuick
import QtQuick.Layouts
import "ascii.js" as A

// Telemetry: CPU / RAM / temp / disk dials and a scrolling down/up network graph
Card {
    id: root
    property var t: ({})
    property var down: []
    property var up: []
    readonly property bool ready: t.cpu !== undefined
    readonly property bool nominal: !ready || ((t.temp || 0) < 82 && t.ram < 90 && t.disk < 90)

    function bytes(n) {
        const u = ["B", "kB", "MB", "GB"];
        let i = 0;
        while (n >= 1000 && i < u.length - 1) { n /= 1000; i++; }
        return (n < 10 && i > 0 ? n.toFixed(1) : Math.round(n)) + " " + u[i] + "/s";
    }

    RowLayout {
        Layout.fillWidth: true
        Txt { text: "TELEMETRY"; font.pixelSize: 14; font.weight: Font.ExtraBold; font.letterSpacing: 1.6; Layout.fillWidth: true }
        Pill { text: root.nominal ? "SYSTEMS NOMINAL" : "CHECK SYSTEMS"; color: root.nominal ? Theme.deep : Theme.warn }
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: 12
        Dial { label: "CPU"; value: root.t.cpu || 0 }
        Dial { label: "RAM"; value: root.t.ram || 0 }
        Dial { label: "TEMP"; value: root.t.temp || 0; alert: 82; text: root.t.temp !== undefined && root.t.temp !== null ? root.t.temp + "°" : "—" }
        Dial { label: "DISK"; value: root.t.disk || 0 }
    }

    Stripe {}

    RowLayout {
        Layout.fillWidth: true
        Label { text: "\u{f01da} DOWN"; color: Theme.ink }
        Txt { text: root.ready ? root.bytes(root.t.rx) : "—"; font.pixelSize: 13; Layout.fillWidth: true }
        Label { text: "\u{f0552} UP"; color: Theme.ink }
        Txt { text: root.ready ? root.bytes(root.t.tx) : "—"; font.pixelSize: 13 }
    }

    Rectangle {
        Layout.fillWidth: true
        implicitHeight: 72
        radius: Theme.retro ? 0 : 14
        color: "transparent"
        border.width: Theme.retro ? 1 : 3
        border.color: Theme.outline
        Canvas {
            id: graph
            anchors.fill: parent
            anchors.margins: 8
            onPaint: {
                const ctx = getContext("2d");
                ctx.reset();
                const d = root.down, u = root.up, n = 60;
                const peak = Math.max(1024, ...d, ...u);
                const x = i => width - (d.length - 1 - i) * (width / (n - 1));
                const y = v => height - (v / peak) * height;
                if (d.length > 1) {
                    ctx.fillStyle = Qt.alpha(Theme.cool, 0.55);
                    ctx.beginPath(); ctx.moveTo(x(0), height);
                    d.forEach((v, i) => ctx.lineTo(x(i), y(v)));
                    ctx.lineTo(x(d.length - 1), height); ctx.closePath(); ctx.fill();
                    ctx.strokeStyle = Theme.accent; ctx.lineWidth = 2.5; ctx.lineJoin = "round";
                    ctx.beginPath();
                    u.forEach((v, i) => i ? ctx.lineTo(x(i), y(v)) : ctx.moveTo(x(i), y(v)));
                    ctx.stroke();
                }
            }
        }
    }

    onTChanged: {
        if (t.rx === undefined) return;
        down = down.concat([t.rx]).slice(-86);   // 86: the retro braille graph is 43 columns
        up = up.concat([t.tx]).slice(-86);
        graph.requestPaint();
    }
    // retro face: ■ meters and braille down / up graphs
    frame: Theme.accent
    badge: nominal ? "SYSTEMS NOMINAL" : "CHECK SYSTEMS"
    badgeFg: nominal ? Theme.accent2 : Theme.panel
    badgeBg: nominal ? Theme.panel : Theme.warn
    retro: Component {
        ColumnLayout {
        spacing: 4
        Mono {
            text: {
                const t = root.tc, has = v => v !== undefined && v !== null;
                const rows = [["CPU ", root.t.cpu, "%"], ["RAM ", root.t.ram, "%"], ["TEMP", root.t.temp, "°"], ["DISK", root.t.disk, "%"]]
                    .map(([n, v, u]) => A.c(t.k, n) + " " + A.meter(v, 30, t) + " " + A.esc(A.left(has(v) ? v + u : "—", 4)));
                return A.lines(rows.concat(["",
                    A.c(t.k, "↓ down") + " " + A.esc(A.fit(root.ready ? root.bytes(root.t.rx) : "—", 14)) + A.c(t.o, "↑ up") + " " + A.esc(root.ready ? root.bytes(root.t.tx) : "—")]));
            }
        }
        Mono {
            art: true
            text: A.lines(A.graph(root.down, 86, 3).map(s => A.c(root.tc.k, s)).concat(A.graph(root.up, 86, 1).map(s => A.c(root.tc.o, s))))
        }
        }
    }
}
