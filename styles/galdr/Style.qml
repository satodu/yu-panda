import QtQuick

// Galdr: primitive Nordic cyberpunk, minimal. Thin lines, angular corners,
// no shadow; glow is expressed only through accent use. No colours here:
// accentRole and surfaceRole name roles on the Tokens singleton.
QtObject {
    readonly property string id: "galdr"
    readonly property string name: "Galdr"
    readonly property int radius: 0
    readonly property int radiusSmall: 0
    readonly property int borderWidth: 1
    readonly property int shadowLevel: 0
    readonly property int padding: 28
    readonly property int gap: 16
    readonly property real iconScale: 1.0
    readonly property string fontFamily: "Inter"
    readonly property int fontWeight: 500
    readonly property real letterSpacing: 2.0
    readonly property bool uppercaseLabels: true
    readonly property real motionScale: 1.0
    readonly property string accentRole: "primary"
    readonly property string surfaceRole: "surface"
    readonly property string indicator: "bar"
}
