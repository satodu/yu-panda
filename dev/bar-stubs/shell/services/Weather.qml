pragma Singleton
import QtQuick
import Quickshell

Singleton {
    property bool available: true
    property int tempNow: 19
    property var current: ({ code: 3 })
    property string city: "São Paulo"
    property var daily: [
        { code: 3, hi: 19, lo: 14 }, { code: 0, hi: 23, lo: 15 }, { code: 61, hi: 21, lo: 16 },
        { code: 3, hi: 18, lo: 13 }, { code: 0, hi: 22, lo: 14 }
    ]
}
