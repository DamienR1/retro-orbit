import QtQuick
import QtQuick.Layouts
import "ascii.js" as A

// Hermes Agent: gateway and Ollama lights, the last session, today's use and the next scheduled job
Card {
    id: root
    property var h: ({})
    property var now: new Date()
    readonly property bool ready: h.installed !== undefined
    readonly property bool up: h.gateway === "running"

    function ago(ts) {
        const s = Math.max(0, now.getTime() / 1000 - ts);
        if (s < 90) return "just now";
        if (s < 3600) return Math.round(s / 60) + " min ago";
        if (s < 86400) return Math.round(s / 3600) + " h ago";
        return Math.round(s / 86400) + " d ago";
    }
    function count(n) { return n >= 1e6 ? (n / 1e6).toFixed(1) + "M" : n >= 1e3 ? (n / 1e3).toFixed(1) + "k" : String(n) }

    component Light: RowLayout {
        property bool on
        property string name
        property string detail
        Layout.fillWidth: true
        spacing: 8
        Rectangle { implicitWidth: 12; implicitHeight: 12; radius: Theme.retro ? 0 : 6; color: parent.on ? "#3E8E5A" : Theme.warn; border.width: Theme.retro ? 1 : 2; border.color: Theme.outline }
        Txt { text: parent.name; font.pixelSize: 13; font.weight: Font.ExtraBold }
        Txt { text: parent.detail; font.pixelSize: 12; color: Theme.muted; Layout.fillWidth: true; horizontalAlignment: Text.AlignRight }
    }

    RowLayout {
        Layout.fillWidth: true
        Txt { text: "HERMES"; font.pixelSize: 14; font.weight: Font.ExtraBold; font.letterSpacing: 1.6; Layout.fillWidth: true }
        Pill {
            visible: root.ready
            text: !root.h.installed ? "NOT INSTALLED" : !root.up ? "OFFLINE" : root.h.busy > 0 ? "WORKING · " + root.h.busy : "STANDING BY"
            color: root.up ? Theme.deep : Theme.warn
        }
    }

    Light {
        name: "Gateway"; on: root.up
        detail: root.up ? (root.h.platforms.length ? root.h.platforms.join(", ") : "running") : (root.h.gateway || "…")
    }
    Light {
        name: "Ollama"; on: !!root.h.ollama
        detail: !root.h.ollama ? "not answering" : root.h.ollama.loaded.length ? root.h.ollama.loaded[0].replace(":latest", "") + " loaded" : "v" + root.h.ollama.version + " · idle"
    }

    Rectangle {
        visible: !!root.h.last
        Layout.fillWidth: true
        implicitHeight: last.implicitHeight + 20
        radius: Theme.retro ? 0 : 16
        color: Theme.accent2
        border.width: Theme.retro ? 1 : 3
        border.color: Theme.outline
        ColumnLayout {
            id: last
            x: 14; y: 10; width: parent.width - 28
            spacing: 4
            Label { text: "LAST SESSION"; color: Theme.ink }
            Txt { text: root.h.last ? root.h.last.title : ""; font.pixelSize: 15; font.weight: Font.ExtraBold; Layout.fillWidth: true }
            Txt {
                text: root.h.last ? root.h.last.model + " · " + root.h.last.messages + " messages · " + root.ago(root.h.last.at) : ""
                font.pixelSize: 12; Layout.fillWidth: true
            }
        }
    }

    Stripe {}

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Tile { label: "TODAY"; value: root.h.today ? root.h.today.sessions + (root.h.today.sessions === 1 ? " chat" : " chats") : "—" }
        Tile { label: "TOKENS"; value: root.h.today ? root.count(root.h.today.tokens) : "—" }
        Tile {
            label: "NEXT JOB"
            value: root.h.next ? Qt.formatTime(new Date(root.h.next.at * 1000), "HH:mm") : "none"
            lit: !!root.h.next && !root.h.next.lastOk
        }
    }
    Txt {
        visible: !!root.h.next
        text: root.h.next ? root.h.next.name + " · last run " + (root.h.next.lastOk ? "ok" : "failed") : ""
        font.pixelSize: 12; color: Theme.muted; Layout.fillWidth: true
    }
    // retro face: gateway / ollama lights, last session, today, next job
    frame: Theme.warn
    badge: !ready ? "" : !h.installed ? "NOT INSTALLED" : !up ? "OFFLINE" : h.busy > 0 ? "WORKING · " + h.busy : "IDLE"
    badgeFg: Theme.panel
    badgeBg: up ? Theme.cool : Theme.warn
    retro: Component {
        Mono {
            text: {
                const t = root.tc, h = root.h, dot = on => A.c(on ? t.y : t.r, "●") + " ";
                const o = h.ollama, plat = h.platforms && h.platforms.length ? h.platforms.join(", ") : "";
                const out = [
                    dot(root.up) + A.esc(A.fit("gateway", 10)) + A.c(t.f, A.fit(root.up ? "running" : (h.gateway || "…"), 13)) + A.c(t.m, A.fit(plat, 17)),
                    dot(!!o) + A.esc(A.fit("ollama", 10)) + (!o ? A.c(t.r, "not answering")
                        : o.loaded.length ? A.c(t.f, A.fit(o.loaded[0].replace(":latest", ""), 13)) + A.c(t.m, "loaded")
                        : A.c(t.f, A.fit("v" + o.version, 13)) + A.c(t.m, "idle")),
                    A.rule(t)];
                if (h.last) { const ago = root.ago(h.last.at); out.push(A.c(t.k, "last ") + " " + A.esc(A.fit(h.last.title, 35 - ago.length)) + " " + A.c(t.m, ago)); }
                out.push(A.c(t.k, "today") + " " + (h.today ? h.today.sessions + (h.today.sessions === 1 ? " chat" : " chats") + " · " + root.count(h.today.tokens) + " tokens" : "—"));
                out.push(A.c(t.k, "next ") + " " + (h.next ? A.esc(A.fit(h.next.name, 28)) + " " + A.c(h.next.lastOk ? t.y : t.r, Qt.formatTime(new Date(h.next.at * 1000), "HH:mm")) : A.c(t.m, "none")));
                return A.lines(out);
            }
        }
    }
}
