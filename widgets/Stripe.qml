import QtQuick
import QtQuick.Layouts

// the four-color mission stripe
RowLayout {
    spacing: 0
    Layout.fillWidth: true
    Repeater {
        model: Theme.stripe
        Rectangle { Layout.fillWidth: true; implicitHeight: 8; radius: index === 0 || index === 3 ? 4 : 0; color: modelData }
    }
}
