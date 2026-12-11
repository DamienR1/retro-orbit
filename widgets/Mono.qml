import QtQuick

// retro card face text: monospace rich text on a fixed 16 px line (built with ascii.js)
Text {
    font.family: Theme.font
    font.pixelSize: 13
    property real stretch: 1   // set by Card.qml to spread lines over a taller box
    property bool art: false   // ASCII art / braille: keep lines touching (Card.qml leaves it alone)
    lineHeight: 16 * stretch
    lineHeightMode: Text.FixedHeight
    color: Theme.ink
    textFormat: Text.RichText
}
