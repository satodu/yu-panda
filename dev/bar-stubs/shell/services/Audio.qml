pragma Singleton
import QtQuick
import Quickshell

Singleton {
    id: root

    component Level: QtObject {
        property string who
        property real volume
        property bool muted: false
        onVolumeChanged: Act.note("act volume", who, Math.round(volume * 100))
        onMutedChanged: Act.note("act mute", who, muted)
    }
    component Node: QtObject {
        property string name
        property string description
        property var properties: ({})
        property QtObject audio: null
    }

    property Node headset: Node {
        name: "bluez_output.headset"; description: "WH-1000XM5"
        audio: Level { who: "output"; volume: 0.64 }
    }
    property Node screenOut: Node {
        name: "alsa_output.hdmi"; description: "Monitor"
        properties: ({ "device.profile.description": "HDMI · DisplayPort" })
        audio: Level { who: "monitor"; volume: 1 }
    }
    property Node microphone: Node {
        name: "alsa_input.usb"; description: "Microfone USB"
        audio: Level { who: "input"; volume: 0.8 }
    }
    property var sink: root.headset
    property var source: root.microphone
    property var outputs: [root.headset, root.screenOut]
    property var inputs: [root.microphone]

    function alive(n) { return !!n; }
    function isBluez(n) { return !!n && n.name.indexOf("bluez") >= 0; }
    function nodeLabel(n) { return n.description; }
    function nodeIcon(n) { return n === root.microphone ? "mic" : isBluez(n) ? "headphones" : "monitor"; }
    function setOutput(n) { if (n) { Act.note("act setOutput", n.name); root.sink = n; } }
    function setInput(n) { if (n) Act.note("act setInput", n.name); }
}
