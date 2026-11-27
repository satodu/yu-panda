import QtQuick
import shell.services

// The song as the pill and the card show it, read from the shell's Media and
// Music services. It keeps the last song while nothing plays, so a piece on its
// way out never goes blank.
Item {
    id: track

    readonly property var player: Media.player
    readonly property bool present: Media.present
    readonly property bool playing: Media.playing

    property string title: ""
    property string artist: ""
    property string album: ""
    // file:// or empty, never a web address
    property string art: ""
    // the player's own name
    property string source: ""

    function nameOf(p) {
        if (!p)
            return "";
        return String(p.identity || String(p.dbusName || "").replace("org.mpris.MediaPlayer2.", "").split(".")[0]);
    }

    readonly property var now: Media.present
        ? [Music.title, Music.artist, Music.album, Music.coverFor(Media.player), track.nameOf(Media.player)]
        : null
    function keep() {
        const n = track.now;
        if (!n)
            return;
        track.title = n[0] || "";
        track.artist = n[1] || "";
        track.album = n[2] || "";
        track.art = n[3] || "";
        track.source = n[4];
    }
    onNowChanged: track.keep()
    Component.onCompleted: track.keep()

    // ── transport ───────────────────────────────────────────────────────
    readonly property bool canToggle: track.present && track.player !== null && track.player.canTogglePlaying
    readonly property bool canPrevious: track.present && track.player !== null && track.player.canGoPrevious
    readonly property bool canNext: track.present && track.player !== null && track.player.canGoNext
    function toggle() { if (track.canToggle) Media.toggle(); }
    function previous() { if (track.canPrevious) track.player.previous(); }
    function next() { if (track.canNext) track.player.next(); }
}
