pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool dnd: false
    onDndChanged: Act.note("act dnd", dnd)
    property bool keepAwake: false
    onKeepAwakeChanged: Act.note("act keepAwake", keepAwake)
    property bool gameMode: false
    onGameModeChanged: Act.note("act gameMode", gameMode)
}
