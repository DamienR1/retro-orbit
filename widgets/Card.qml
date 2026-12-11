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
    implicitHeight: Math.max(inner.implicitHeight + pad * 2, useRetro && face.item ? face.item.implicitHeight * faceScale + 22 + 12 : 0)
    // the retro face is scaled up to fill the new-age card's box (as wide as fits, never below 13 px),
    // then its lines are spread out (lineK, up to 1.8×) to use the height
    readonly property real faceRoom: inner.implicitHeight + pad * 2 - 34
    property real lineK: 1
    readonly property real faceScale: !face.item ? 1 : Math.max(1, Math.min(1.8, (cardWidth - 28) / Math.max(1, face.item.implicitWidth),
                                                                            faceRoom / Math.max(1, face.item.implicitHeight / lineK)))
    function stretchLines() {
        if (!face.item) return;
        // text grows with lineK but gaps don't, so this only ever undershoots and settles in a few passes
        const k = Math.max(1, Math.min(1.8, lineK * faceRoom / Math.max(1, face.item.implicitHeight * faceScale)));
        if (Math.abs(k - lineK) > 0.02) lineK = k;
        const walk = it => { if (it.stretch !== undefined && !it.art) it.stretch = lineK; for (const ch of it.children) walk(ch); };
        walk(face.item);
    }
    onFaceRoomChanged: Qt.callLater(stretchLines)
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
        x: 14 + Math.max(0, (card.cardWidth - 28 - (item ? item.implicitWidth * card.faceScale : 0)) / 2)
        y: 22 + Math.max(0, (card.faceRoom - (item ? item.implicitHeight * card.faceScale : 0)) / 2)
        onImplicitHeightChanged: Qt.callLater(card.stretchLines)
        onLoaded: Qt.callLater(card.stretchLines)
        scale: card.faceScale
        transformOrigin: Item.TopLeft
    }
}
