pragma Singleton
// Desktop widget colors on Omarchy: the theme's shell.toml [orbit] values
// (written by build-themes.py), else the plain Omarchy theme colors.
import Quickshell
import Quickshell.Io
import QtQuick
import qs.Commons
import qs.Commons as Commons

Singleton {
    id: theme
    function pick(key, fallback) {
        var v = Commons.Color.shellValues["orbit." + key]
        return v ? v : fallback
    }
    // new age: cream sticker cards; retro (btop, panels and plain Omarchy bars): dark btop boxes in the theme's
    // own background and text colors, as in retro-orbit/variants/retro/templates/widgets-theme.qml
    readonly property color panel:    retro ? pick("bg", Commons.Color.background) : pick("panel", Commons.Color.foreground)
    readonly property color ink:      retro ? pick("fg", Commons.Color.foreground) : pick("ink", Commons.Color.background)
    readonly property color outline:  retro ? pick("muted", Commons.Color.muted) : pick("outline", Commons.Color.background)
    readonly property color deep:     retro ? pick("bg2", Commons.Color.background) : pick("deep", Commons.Color.background)
    readonly property color cream:    pick("fg", Commons.Color.foreground)
    readonly property color accent:   Commons.Color.accent
    readonly property color accentInk: retro ? pick("bg", Commons.Color.background) : pick("accent-ink", Commons.Color.background)
    readonly property color accent2:  pick("accent2", Commons.Color.warning)
    readonly property color cool:     pick("cool", Commons.Color.accent)
    readonly property color warn:     pick("warn", Commons.Color.urgent)
    readonly property color muted:    retro ? pick("cool", Commons.Color.accent) : pick("muted", Commons.Color.muted)
    readonly property var stripe: [pick("s1", Commons.Color.accent), pick("s2", Commons.Color.warning), pick("s3", Commons.Color.accent), pick("s4", Commons.Color.urgent)]
    readonly property string name: ""
    readonly property bool omarchy: true   // the cards word their setup hints for Omarchy
    readonly property string font: Commons.Style.font.family
    // retro design (square btop boxes, titles in the top border) with the btop, panels and plain Omarchy bars
    property bool retro: false
    property FileView barStyle: FileView {
        path: Quickshell.env("HOME") + "/.config/omarchy/orbit-bar-style"
        watchChanges: true
        printErrors: false
        onFileChanged: reload()
        onLoaded: { var s = text().trim(); theme.retro = s === "btop" || s === "panels" || s === "omarchy" }
        onLoadFailed: theme.retro = false
    }
}
