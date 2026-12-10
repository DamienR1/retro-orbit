import QtQuick
import QtQuick.Layouts

// Mission clock: elapsed days since the Arch install, big time, date, sol/week/launch tiles
Card {
    id: root
    required property date now
    property string launch: ""   // YYYY-MM-DD

    readonly property date launchDate: launch ? new Date(launch + "T00:00:00") : now
    readonly property int missionDay: Math.floor((midnight(now) - midnight(launchDate)) / 86400000) + 1
    readonly property int sol: Math.round((midnight(now) - new Date(now.getFullYear(), 0, 1)) / 86400000) + 1
    readonly property int yearDays: (new Date(now.getFullYear(), 1, 29).getMonth() === 1) ? 366 : 365

    function midnight(d) { return new Date(d.getFullYear(), d.getMonth(), d.getDate()) }
    function isoWeek(d) {
        const t = midnight(d);
        t.setDate(t.getDate() + 3 - (t.getDay() + 6) % 7);   // Thursday of this week
        const jan4 = new Date(t.getFullYear(), 0, 4);
        return 1 + Math.round(((t - jan4) / 86400000 - 3 + (jan4.getDay() + 6) % 7) / 7);
    }
    function pad3(n) { return ("00" + n).slice(-3) }

    RowLayout {
        Layout.fillWidth: true
        Pill { text: "MISSION DAY " + root.pad3(Math.max(1, root.missionDay)) }
        Item { Layout.fillWidth: true }
        Label { text: "RETRO · " + Theme.name.split(" · ")[0].toUpperCase() }
    }

    RowLayout {
        spacing: 8
        Txt { text: Qt.formatDateTime(root.now, "hh:mm AP").split(" ")[0]; font.pixelSize: 92; font.weight: Font.ExtraBold; font.letterSpacing: -3 }
        Txt { text: Qt.formatDateTime(root.now, "AP"); font.pixelSize: 24; font.weight: Font.ExtraBold; color: Theme.accent; Layout.alignment: Qt.AlignBottom; Layout.bottomMargin: 14 }
    }

    Txt { text: Qt.formatDateTime(root.now, "dddd · dd MMMM yyyy"); font.pixelSize: 17; Layout.fillWidth: true; Layout.topMargin: -8 }

    Stripe {}

    RowLayout {
        Layout.fillWidth: true
        spacing: 10
        Tile { label: "SOL"; value: root.sol + "/" + root.yearDays }
        Tile { label: "WEEK"; value: String(root.isoWeek(root.now)) }
        Tile { label: "LAUNCHED"; value: root.launch ? Qt.formatDate(root.launchDate, "dd MMM") : "—"; lit: true }
    }
}
