import QtQuick

// Adwaita: GNOME's calm, rounded, flat look, drawn as a yu-panda style. Shape,
// type and motion only. No colours here: roles name entries of the Tokens/Theme
// colour scheme. The numbers follow libadwaita 1.10 (Ryoku's Adwaita guide,
// design.md): 12 for a card, 9 for a button, no border, a small soft shadow.
QtObject {
    readonly property string id: "adwaita"
    readonly property string name: "Adwaita"

    readonly property int radius: 12
    readonly property int radiusSmall: 9
    readonly property int borderWidth: 0
    readonly property int shadowLevel: 1

    readonly property int padding: 18
    readonly property int gap: 12
    readonly property real iconScale: 1.0

    readonly property string fontFamily: "Adwaita Sans"
    readonly property string displayFamily: "Adwaita Sans"
    readonly property string monoFamily: "Adwaita Mono"
    readonly property int fontWeight: 400
    readonly property real letterSpacing: 0
    readonly property bool uppercaseLabels: false

    readonly property real motionScale: 1.0

    readonly property string accentRole: "primary"
    readonly property string surfaceRole: "surface"
    readonly property string indicator: "pill"

    // Shape and motion character (not colours). See docs/TASKS.md, Style contract.
    readonly property string shape: "round"
    readonly property int chamferSize: 0
    readonly property string chamferCorners: "all"
    readonly property real edgeRoughness: 0
    readonly property string motionKind: "ease"
    readonly property real glow: 0

    // Decoration (see docs/TASKS.md, Style contract). Only "Aa" for the preview card.
    readonly property string decor: ""
    readonly property string secondaryRole: "secondary"
    readonly property string decorGlyphs: "Aa"
}
