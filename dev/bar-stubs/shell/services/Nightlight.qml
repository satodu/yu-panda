pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool on: true
    property int temperature: 4000
    function toggle() {
        on = !on;
        Act.note("act night", on);
    }
    function setTemperature(kelvin) {
        temperature = kelvin;
        Act.note("act warmth", kelvin);
    }
}
