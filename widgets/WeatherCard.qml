import QtQuick
import QtQuick.Layouts
import "ascii.js" as A

// Surface conditions: current weather, hi/lo, wind, humidity, five-day strip (Open-Meteo via data.py)
Card {
    id: root
    property var w: ({})
    readonly property bool ready: w.temp !== undefined

    RowLayout {
        Layout.fillWidth: true
        Txt { text: root.w.city || "WEATHER"; font.pixelSize: 14; font.weight: Font.ExtraBold; font.letterSpacing: 1.6; Layout.fillWidth: true }
        Pill { text: "SURFACE CONDITIONS" }
    }

    Txt {
        visible: !root.ready
        text: root.w.error || "Scanning the skies…"
        color: Theme.muted
        wrapMode: Text.Wrap
        Layout.fillWidth: true
    }

    RowLayout {
        visible: root.ready
        Layout.fillWidth: true
        ColumnLayout {
            spacing: 2
            Layout.fillWidth: true
            Txt { text: root.w.temp + "°"; font.pixelSize: 80; font.weight: Font.ExtraBold; font.letterSpacing: -3 }
            Txt { text: root.w.label + " · feels " + root.w.feels + "°"; font.pixelSize: 15; Layout.fillWidth: true }
        }
        Txt { text: root.w.icon || ""; font.pixelSize: 88; color: Theme.accent; elide: Text.ElideNone }
    }

    RowLayout {
        visible: root.ready
        Layout.fillWidth: true
        spacing: 10
        Tile { label: "HI / LO"; value: root.w.hi + "°/" + root.w.lo + "°" }
        Tile { label: "WIND"; value: root.w.wind || "" }
        Tile { label: "HUMIDITY"; value: root.w.humidity + "%" }
    }

    Stripe {}

    RowLayout {
        visible: root.ready
        Layout.fillWidth: true
        spacing: 8
        Repeater {
            model: root.w.forecast || []
            Rectangle {
                Layout.fillWidth: true
                implicitHeight: day.implicitHeight + 16
                radius: Theme.retro ? 0 : 14
                color: index === 0 ? Theme.accent2 : "transparent"
                border.width: Theme.retro ? 1 : 3
                border.color: Theme.outline
                ColumnLayout {
                    id: day
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: 8
                    spacing: 2
                    Label { text: modelData.day; color: Theme.ink; Layout.alignment: Qt.AlignHCenter }
                    Txt { text: modelData.icon; font.pixelSize: 26; elide: Text.ElideNone; Layout.alignment: Qt.AlignHCenter }
                    Txt { text: modelData.hi + "°"; font.pixelSize: 14; font.weight: Font.ExtraBold; Layout.alignment: Qt.AlignHCenter }
                }
            }
        }
    }
    // retro face: ASCII sky, temperature, conditions, four-day strip
    readonly property var art: ({
        sun:    ["   \\   /", "    .-.", " ― (   ) ―", "    `-'", "   /   \\"],
        partly: ["   \\ | /", " -- .-. --", "   (   ).-.", "  (___(___))", ""],
        cloud:  ["", "     .--.", "  .-(    ).", " (___.__)__)", ""],
        fog:    ["", " _ - _ - _ -", "  _ - _ - _", " _ - _ - _ -", ""],
        rain:   ["     .-.", "    (   ).", "   (___(__)", "    ' ' ' '", "   ' ' ' '"],
        snow:   ["     .-.", "    (   ).", "   (___(__)", "    *  *  *", "   *  *  *"],
        storm:  ["     .-.", "    (   ).", "   (___(__)", "    ,/' ,/'", "   /'  /'"]
    })
    function sky(label) {
        const l = (label || "").toLowerCase();
        return l.indexOf("thunder") >= 0 ? "storm" : l.indexOf("snow") >= 0 ? "snow" : l.indexOf("rain") >= 0 || l.indexOf("drizzle") >= 0 ? "rain"
             : l.indexOf("fog") >= 0 ? "fog" : l.indexOf("overcast") >= 0 ? "cloud" : l.indexOf("partly") >= 0 ? "partly" : l.indexOf("clear") >= 0 ? "sun" : "cloud";
    }
    function skyColor(k) { return k === "sun" || k === "partly" ? tc.y : k === "snow" ? tc.f : tc.k }
    frame: Theme.accent2
    badge: (w.city || "weather").toLowerCase()
    retro: Component {
        ColumnLayout {
            spacing: 0
            Mono {
                visible: !root.ready
                text: A.c(root.tc.m, root.w.error || "scanning the skies…")
                wrapMode: Text.Wrap; Layout.fillWidth: true; Layout.maximumWidth: 224
            }
            RowLayout {
                visible: root.ready
                spacing: 18
                Mono { art: true; readonly property string k: root.sky(root.w.label); text: A.lines(root.art[k].map(s => A.c(root.skyColor(k), s))) }
                ColumnLayout {
                    spacing: 0
                    Text {
                        text: root.w.temp + "°" + ((root.w.wind || "").indexOf("mph") >= 0 ? "F" : "C")
                        font.family: Theme.font; font.pixelSize: 24; font.weight: Font.ExtraBold; color: Theme.ink
                    }
                    Mono {
                        readonly property var t: root.tc
                        text: A.lines([A.c(t.k, A.fit((root.w.label || "").toLowerCase(), 14)),
                            A.c(t.k, "feels") + " " + root.w.feels + "°",
                            A.c(t.k, "wind ") + " " + A.esc(A.fit(root.w.wind || "", 10)),
                            A.c(t.k, "hum  ") + " " + root.w.humidity + "%",
                            A.c(t.k, "hi") + " " + root.w.hi + "° " + A.c(t.k, "lo") + " " + root.w.lo + "°"])
                    }
                }
            }
            Mono {
                visible: root.ready
                Layout.topMargin: 10
                text: {
                    const days = (root.w.forecast || []).slice(0, 4).map(f =>
                        A.c(root.tc.k, f.day) + " " + A.esc(A.fit(f.hi + "°", 4)) + A.c(root.skyColor(root.sky(f.label)), f.icon));
                    return A.lines([A.rule(root.tc), days.slice(0, 2).join(A.esc("     ")), days.slice(2).join(A.esc("     "))]);
                }
            }
        }
    }
}
