pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool dnd: false
    onDndChanged: Act.note("act dnd", dnd)
}
