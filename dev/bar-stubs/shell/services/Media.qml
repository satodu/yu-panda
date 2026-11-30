pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root
    property QtObject track: QtObject {
        property string trackTitle: "Officially Missing You"
        property string trackArtist: "Tamia"
        property string trackAlbum: "Midi Mafia Mix"
        property string trackArtUrl: ""
        property string identity: "Spotify"
        property real length: 238
        property real position: 134
        property bool canSeek: true
        property bool canGoNext: true
        property bool canGoPrevious: true
        property bool canControl: true
        property bool volumeSupported: true
        property real volume: 0.7
        property bool isPlaying: true
        property real last: 134
        onPositionChanged: if (position !== last) { last = position; Act.note("act seek", Math.round(position)); }
        onVolumeChanged: Act.note("act playerVolume", Math.round(volume * 100))
        function next() { Act.note("act next"); }
        function previous() { Act.note("act previous"); }
    }
    property var player: root.track
    property bool present: root.player !== null
    readonly property bool playing: root.player !== null && root.player.isPlaying
    function toggle() {
        Act.note("act playPause");
        root.track.isPlaying = !root.track.isPlaying;
    }
}
