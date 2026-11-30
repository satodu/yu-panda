pragma Singleton
import QtQuick
import Quickshell

Singleton {
    readonly property bool wired: Quickshell.env("YU_NET") === "ethernet"
    property string kind: wired ? "ethernet" : "wifi"
    property bool wifiPresent: !wired
    property bool wifiRadio: true
    property string activeSsid: wired ? "" : "Casa 5G"
    property real level: 0.8
    property var accessPoints: wired ? [] : [
        { ssid: "Casa 5G", security: "WPA2", saved: true, strength: 90, bssid: "a" },
        { ssid: "Vizinho 2G", security: "WPA2", saved: false, strength: 61, bssid: "b" },
        { ssid: "Cafeteria", security: "None", saved: false, strength: 40, bssid: "c" }
    ]
    property real downBps: 13002342
    property real upBps: 1153434
    property int trafficOwners: 0
    function setTrafficActive(owner, on) { Act.note("poll traffic", on); }
    function refresh() { Act.note("act wifiScan"); }
    function setWifiEnabled(on) { Act.note("act wifi", on); wifiRadio = on; }
    function connectWifi(ssid, password, bssid, hidden) { Act.note("act connectWifi", ssid); }
}
