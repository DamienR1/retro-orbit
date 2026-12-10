import QtQuick
import QtQuick.Layouts

// a widget's contents with its padding; the cream face and outline are drawn by
// Floating.qml, sized up to whole grid squares so every edge lands on the grid
Item {
    id: card
    default property alias content: inner.data
    property int cardWidth: 380
    readonly property int pad: 26
    implicitWidth: cardWidth
    implicitHeight: inner.implicitHeight + pad * 2
    ColumnLayout {
        id: inner
        x: card.pad; y: card.pad
        width: card.cardWidth - 2 * card.pad
        spacing: 12
    }
}
