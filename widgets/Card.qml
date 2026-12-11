import QtQuick
import QtQuick.Layouts

// a widget's contents with its padding; the cream face and outline are drawn by
// Floating.qml, sized up to whole grid squares so every edge lands on the grid
Item {
    id: card
    default property alias content: inner.data
    property int cardWidth: 380
    readonly property int pad: 26
    // retro design: the card's btop face (built with ascii.js) replaces the contents, and
    // Floating.qml draws the box in `frame` with `badge` on the top edge's right end
    property Component retro: null
    property string badge: ""
    property color badgeFg: Theme.cool
    property color badgeBg: Theme.panel
    property color frame: Theme.cream
    readonly property bool useRetro: Theme.retro && retro !== null
    readonly property var tc: ({ k: "" + Theme.cool, y: "" + Theme.accent2, o: "" + Theme.accent, r: "" + Theme.warn,
                                 m: "" + Theme.outline, f: "" + Theme.ink, bg: "" + Theme.panel })
    // retro faces keep the new-age card's size, so both designs share the same default grid spots
    implicitWidth: cardWidth
    implicitHeight: Math.max(inner.implicitHeight + pad * 2, useRetro && face.item ? face.item.implicitHeight + 22 + 12 : 0)
    ColumnLayout {
        id: inner
        opacity: card.useRetro ? 0 : 1   // still laid out (it sets the size), just not shown or clickable
        enabled: !card.useRetro
        x: card.pad; y: card.pad
        width: card.cardWidth - 2 * card.pad
        spacing: 12
    }
    Loader {
        id: face
        active: card.useRetro
        sourceComponent: card.retro
        x: 14; y: 22
        width: card.cardWidth - 28   // at least 43 columns of 13 px JetBrains Mono
    }
}
