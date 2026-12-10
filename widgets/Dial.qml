import QtQuick
import QtQuick.Layouts

// round gauge: track ring, value arc (warn color past `alert`), value in the middle, label under
ColumnLayout {
    id: dial
    property real value: 0          // 0-100
    property string text: Math.round(value) + "%"
    property string label
    property real alert: 90
    spacing: 4
    Layout.fillWidth: true

    Canvas {
        id: ring
        Layout.alignment: Qt.AlignHCenter
        implicitWidth: 68; implicitHeight: 68
        onPaint: {
            const ctx = getContext("2d"), c = width / 2, r = c - 6;
            const start = Math.PI * 0.75, sweep = Math.PI * 1.5;
            ctx.reset();
            ctx.lineWidth = 8; ctx.lineCap = "round";
            ctx.strokeStyle = Qt.alpha(Theme.ink, 0.15);
            ctx.beginPath(); ctx.arc(c, c, r, start, start + sweep); ctx.stroke();
            const v = Math.max(0, Math.min(100, dial.value)) / 100;
            if (v > 0) {
                ctx.strokeStyle = dial.value >= dial.alert ? Theme.warn : Theme.accent;
                ctx.beginPath(); ctx.arc(c, c, r, start, start + sweep * v); ctx.stroke();
            }
        }
        Connections { target: dial; function onValueChanged() { ring.requestPaint() } }
        Txt { anchors.centerIn: parent; text: dial.text; font.pixelSize: 15; font.weight: Font.ExtraBold; elide: Text.ElideNone }
    }
    Label { text: dial.label; color: Theme.ink; Layout.alignment: Qt.AlignHCenter }
}
