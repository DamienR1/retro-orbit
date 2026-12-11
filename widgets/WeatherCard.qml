import QtQuick
import QtQuick.Layouts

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
}
