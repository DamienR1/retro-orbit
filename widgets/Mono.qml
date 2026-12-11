import QtQuick

// retro card face text: monospace rich text on a fixed 16 px line (built with ascii.js)
Text {
    font.family: Theme.font
    font.pixelSize: 13
    lineHeight: 16
    lineHeightMode: Text.FixedHeight
    color: Theme.ink
    textFormat: Text.RichText
}
