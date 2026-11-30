#!/usr/bin/env python3
"""Make a staged YuStyle.qml read only: the store's pop-up designs may not start
processes, so the copy they ship does not make the settings folder. It looks for
the file again until Yu Settings has written it.

Usage: dev/readonly-style.py <staged YuStyle.qml>
"""
import re
import sys
from pathlib import Path

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
text, blocks = re.subn(
    r"    // FileView does not create the folder\. Make it[^\n]*\n    Process \{\n        id: mkdir\n.*?\n    \}\n",
    """    // the file may not exist yet: look again
    Timer {
        interval: 5000
        repeat: true
        running: file.text() === ""
        onTriggered: file.reload()
    }
""", text, flags=re.S)
text = re.sub(r" *// The folder may be gone too[^\n]*\n *// which reloads once it exists\.\n", "", text)
text, calls = re.subn(r"\n *mkdir\.running = true;", "", text)
if blocks != 1 or calls != 2 or "Process" in text or "mkdir" in text:
    sys.exit("YuStyle.qml changed: update dev/readonly-style.py")
path.write_text(text, encoding="utf-8")
