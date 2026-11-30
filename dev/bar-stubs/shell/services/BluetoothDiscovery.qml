pragma Singleton
import QtQuick
import Quickshell

Singleton {
    function setDiscovering(owner, adapter, on) { Act.note("poll bluetoothSearch", on); }
}
