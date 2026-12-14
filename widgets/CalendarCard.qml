import QtQuick
import QtQuick.Layouts
import "ascii.js" as A

// Month grid with event dots + today's agenda (iCal link via data.py)
Card {
    id: root
    required property date now
    property var cal: ({ configured: false, days: [], today: [] })
    property int monthOffset: 0

    readonly property date shown: new Date(now.getFullYear(), now.getMonth() + monthOffset, 1)
    readonly property int lead: (shown.getDay() + 6) % 7          // Monday-first blanks
    readonly property int monthDays: new Date(shown.getFullYear(), shown.getMonth() + 1, 0).getDate()
    readonly property int cells: Math.ceil((lead + monthDays) / 7) * 7
    readonly property string todayIso: iso(now)

    function iso(d) { return Qt.formatDate(d, "yyyy-MM-dd") }

    RowLayout {
        Layout.fillWidth: true
        Txt { text: Qt.formatDate(root.shown, "MMMM").toUpperCase(); font.pixelSize: 21; font.weight: Font.ExtraBold; font.letterSpacing: 1 }
        Txt { text: Qt.formatDate(root.shown, "yyyy"); font.pixelSize: 21; font.weight: Font.ExtraBold; color: Theme.accent; Layout.fillWidth: true }
        Repeater {
            model: [{ glyph: "\u{f0141}", step: -1 }, { glyph: "\u{f0142}", step: 1 }]
            Rectangle {
                implicitWidth: 34; implicitHeight: 34; radius: Theme.retro ? 0 : 17
                color: nav.containsMouse ? Theme.accent2 : "transparent"
                border.width: Theme.retro ? 1 : 3; border.color: Theme.outline
                Txt { anchors.centerIn: parent; text: modelData.glyph; font.pixelSize: 18; elide: Text.ElideNone }
                MouseArea {
                    id: nav
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.monthOffset += modelData.step
                }
            }
        }
    }

    GridLayout {
        Layout.fillWidth: true
        columns: 7
        columnSpacing: 6
        rowSpacing: 6
        Repeater {
            model: ["MO", "TU", "WE", "TH", "FR", "SA", "SU"]
            Label { text: modelData; color: index > 4 ? Theme.warn : Theme.muted; horizontalAlignment: Text.AlignHCenter; Layout.fillWidth: true }
        }
        Repeater {
            model: root.cells
            Rectangle {
                readonly property int day: index - root.lead + 1
                readonly property bool real: day >= 1 && day <= root.monthDays
                readonly property string dayIso: root.iso(new Date(root.shown.getFullYear(), root.shown.getMonth(), day))
                readonly property bool today: real && dayIso === root.todayIso
                Layout.fillWidth: true
                implicitHeight: 36
                radius: Theme.retro ? 0 : 11
                opacity: real ? 1 : 0
                color: today ? Theme.accent : "transparent"
                border.width: Theme.retro ? 1 : (today ? 3 : 2)
                border.color: today ? Theme.outline : Qt.alpha(Theme.ink, 0.18)
                Txt {
                    anchors.centerIn: parent
                    anchors.verticalCenterOffset: -3
                    text: parent.real ? parent.day : ""
                    font.weight: parent.today ? Font.ExtraBold : Font.Bold
                    color: parent.today ? Theme.accentInk : Theme.ink
                }
                Rectangle {
                    visible: parent.real && root.cal.days.indexOf(parent.dayIso) !== -1
                    width: 5; height: 5; radius: Theme.retro ? 0 : 3
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.bottom: parent.bottom; anchors.bottomMargin: 5
                    color: parent.today ? Theme.accentInk : Theme.cool
                }
            }
        }
    }

    Stripe {}

    Label { text: "TODAY · " + Qt.formatDate(root.now, "ddd dd").toUpperCase() }

    Txt {
        visible: !root.cal.configured || !!root.cal.error || root.cal.today.length === 0
        text: !root.cal.configured ? (Theme.omarchy ? "Link a calendar: SUPER+SPACE → Setup → Retro Orbit → Calendar link" : "Link a calendar: SUPER+SPACE → Setup → Calendar link")
            : root.cal.error ? root.cal.error : "No events today. Clear skies."
        color: Theme.muted
        wrapMode: Text.Wrap
        Layout.fillWidth: true
    }

    Repeater {
        model: (root.cal.today || []).slice(0, 3)
        Rectangle {
            Layout.fillWidth: true
            implicitHeight: 38
            radius: Theme.retro ? 0 : 13
            color: index === 0 ? Theme.accent : "transparent"
            border.width: Theme.retro ? 1 : 3
            border.color: Theme.outline
            RowLayout {
                anchors.fill: parent
                anchors.leftMargin: 12; anchors.rightMargin: 12
                spacing: 12
                Txt { text: modelData.time; font.pixelSize: 13; font.weight: Font.ExtraBold; Layout.preferredWidth: 62; color: index === 0 ? Theme.accentInk : Theme.ink }
                Txt { text: modelData.title; Layout.fillWidth: true; color: index === 0 ? Theme.accentInk : Theme.ink }
            }
        }
    }
    // retro face: text month grid, today highlighted, event days in accent, today's agenda
    badge: Qt.formatDate(shown, "MMMM yyyy").toLowerCase()
    retro: Component {
        Mono {
            text: {
                const t = root.tc, out = [A.c(t.k, [" mo", " tu", " we", " th", " fr", " sa", " su"].join(" "))];
                for (let w = 0; w * 7 < root.cells; w++) {
                    let line = "";
                    for (let i = 0; i < 7; i++) {
                        const day = w * 7 + i - root.lead + 1, real = day >= 1 && day <= root.monthDays;
                        const iso = root.iso(new Date(root.shown.getFullYear(), root.shown.getMonth(), day));
                        const s = real ? String(day) : "";
                        line += A.esc((i ? " " : "") + " ".repeat(3 - s.length));
                        line += !real ? "" : iso === root.todayIso ? A.hl(t.o, t.bg, s)
                              : root.cal.days.indexOf(iso) !== -1 ? A.c(t.o, s, true) : A.esc(s);
                    }
                    out.push(line);
                }
                out.push(A.rule(t, 27));
                const ev = root.cal.today || [];
                out.push(A.c(t.k, "today"));
                if (!root.cal.configured) out.push(A.c(t.m, "link a calendar:"), A.c(t.m, Theme.omarchy ? "menu → setup → retro orbit" : "SUPER+SPACE → Setup"));
                else if (root.cal.error) out.push(A.c(t.r, A.fit(root.cal.error, 27)));
                else if (!ev.length) out.push(A.c(t.m, "— nothing scheduled —"));
                else ev.slice(0, 3).forEach(e => out.push(A.c(t.y, A.fit(e.time, 6)) + A.esc(A.fit(e.title, 21))));
                return A.lines(out);
            }
        }
    }
}
