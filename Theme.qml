pragma Singleton
import QtQuick
import Quickshell

// Origin OS design tokens
// Mirrors tokens.css from the design mockup (origin-branding/design).
// Change a value here and every component follows.
Singleton {
    // Colours
    readonly property color surface: "#0B1F19"        // bar, dock, panels, windows
    readonly property color surfaceRaised: "#18302A"  // tiles, toggles (off), inputs
    readonly property color surfaceHover: "#22403A"   // hover on raised things
    readonly property color accent: "#7FB5AE"         // toggle on, selection
    readonly property color accentText: "#06140F"     // text/icons on the accent (never name a property on + Capital: QML reads it as a signal)
    readonly property color text: "#EEF3F1"
    readonly property color textDim: "#93A9A2"
    readonly property color danger: "#E5484D"          // close button, low battery

    // Section colours
    readonly property color cBlue: "#6FA8DC"
    readonly property color cViolet: "#A38BD8"
    readonly property color cAmber: "#E8B04B"
    readonly property color cCoral: "#E07A5F"
    readonly property color cTeal: "#7FB5AE"
    readonly property color cPink: "#E58BB2"
    readonly property color cGreen: "#7BC47F"
    readonly property color cSky: "#5FC0D3"

    // Shape
    readonly property int radiusPanel: 28
    readonly property int radiusTile: 18
    readonly property int radiusItem: 14

    // Sizes
    readonly property int barWidth: 80
    readonly property int dockHeight: 60
    readonly property int edge: 20                    // distance from screen edges

    // Type
    readonly property string fontFamily: "Geist"
    readonly property int textXs: 12
    readonly property int textSm: 14
    readonly property int textMd: 16
    readonly property int textLg: 20
    readonly property int clockBar: 30

    // Motion: only opacity, position and scale are animated (cheap on the HD 3000)
    readonly property int durFast: 140
    readonly property int dur: 260
    readonly property int durSlow: 420
    readonly property int stagger: 16                 // delay between items appearing in a group
}
