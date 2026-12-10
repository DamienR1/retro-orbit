import QtQuick
import QtQuick.Layouts

// sticker card: cream face, thick outline, solid drop shadow
Item {
    id: card
    default property alias content: inner.data
    property int cardWidth: 380
    readonly property int pad: 22
    implicitWidth: cardWidth + 6
    implicitHeight: inner.implicitHeight + pad * 2 + 8 + 6
    Rectangle { x: 6; y: 6; width: card.cardWidth; height: card.height - 6; radius: 26; color: Theme.outline }
    Rectangle {
        width: card.cardWidth; height: card.height - 6
        radius: 26
        color: Theme.panel
        border.width: 4
        border.color: Theme.outline
        ColumnLayout {
            id: inner
            x: card.pad + 4; y: card.pad + 4
            width: card.cardWidth - 2 * (card.pad + 4)
            spacing: 12
        }
    }
}
