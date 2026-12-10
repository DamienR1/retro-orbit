import QtQuick

// dark rounded tag: MISSION DAY 011, SURFACE CONDITIONS
Rectangle {
    property alias text: label.text
    implicitWidth: label.implicitWidth + 24
    implicitHeight: 26
    radius: 13
    color: Theme.deep
    Label { id: label; anchors.centerIn: parent; color: Theme.accent2 }
}
