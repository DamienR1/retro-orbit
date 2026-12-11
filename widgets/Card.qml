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
    implicitWidth: useRetro ? 364 : cardWidth
    implicitHeight: useRetro ? (face.item ? face.item.implicitHeight : 0) + 22 + 12 : inner.implicitHeight + pad * 2
    ColumnLayout {
        id: inner
        visible: !card.useRetro
        x: card.pad; y: card.pad
        width: card.cardWidth - 2 * card.pad
        spacing: 12
    }
    Loader {
        id: face
        active: card.useRetro
        sourceComponent: card.retro
        x: 14; y: 22
        width: 336   // 43 columns of 13 px JetBrains Mono
    }
}
