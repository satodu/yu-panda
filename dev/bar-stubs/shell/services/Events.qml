pragma Singleton
import QtQuick
import Quickshell

// A stand-in for Ryoku's calendar events: kept in memory.
Singleton {
    id: root
    property var events: [{ id: 1, date: "2026-11-30", time: "09:30", text: "Daily do time" },
        { id: 2, date: "2026-11-30", time: "14:00", text: "Dentista" },
        { id: 3, date: "2026-11-27", time: "", text: "Aniversário" }]
    property int nextId: 4
    function forDate(key) { return root.events.filter(e => e.date === key); }
    function addEntry(date, raw) {
        const text = String(raw).trim();
        if (!text)
            return false;
        const m = text.match(/^(\d{1,2}:\d{2})\s+(.+)$/);
        root.events = root.events.concat([{ id: root.nextId++, date: date, time: m ? m[1] : "", text: m ? m[2] : text }]);
        Act.note("act event add", date, text);
        return true;
    }
    function remove(id) {
        root.events = root.events.filter(e => e.id !== id);
        Act.note("act event remove", id);
    }
}
