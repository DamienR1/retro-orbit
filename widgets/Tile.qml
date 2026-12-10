import QtQuick
import QtQuick.Layouts

// outlined stat tile: small label over a value
Rectangle {
    property string label
    property string value
    property bool lit: false
    Layout.fillWidth: true
    implicitHeight: col.implicitHeight + 16
    radius: 14
    color: lit ? Theme.accent2 : "transparent"
    border.width: 3
    border.color: Theme.outline
    ColumnLayout {
        id: col
        x: 12; y: 8; width: parent.width - 24
        spacing: 2
        Label { text: parent.parent.label; color: parent.parent.lit ? Theme.ink : Theme.muted; Layout.fillWidth: true }
        Txt { text: parent.parent.value; font.pixelSize: 15; font.weight: Font.ExtraBold; Layout.fillWidth: true }
    }
}
