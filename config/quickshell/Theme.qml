pragma Singleton
import QtQuick

QtObject {
    // Palette — Solid Ghostty Gray (#1e1e1e) + Off-White Monochrome
    readonly property color bg:       "#1e1e1e"
    readonly property color border:   "#2e2e2e"
    readonly property color fg:       "#d4d4d4"
    readonly property color fgBright: "#ffffff"
    readonly property color muted:    "#737373"
    readonly property color accent:   "#e4e4e7"
    readonly property color danger:   "#f87171"

    // Typography & layout
    readonly property string fontFamily: "JetBrainsMono Nerd Font"
    readonly property int fontSize:      13
    readonly property int barHeight:     30
}
