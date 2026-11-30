"""A stand-in for the ryoku-shell socket of dev/bar-real.sh: it answers the
weather and network subscriptions with one frame each and prints every call it
receives. Usage: daemon.py <socket-path>"""
import json
import socket
import sys
import threading

FRAMES = {
    "weather": {
        "status": "loaded", "hasData": True, "city": "Sao Paulo",
        "current": {"code": 3, "temp": 18, "temperature": "18°C", "isDay": False},
        "daily": [{"code": c, "hi": h, "lo": h - 7} for c, h in ((53, 24), (61, 23), (0, 26), (3, 22), (95, 21))],
    },
    "network": {
        "wifi": {"present": False, "enabled": True, "connectivity": "Disconnected"},
        "wired": {"present": True, "connectivity": "Connected"},
        "connection": {"kind": "ethernet", "connectivity": "full", "online": True},
        "accessPoints": [],
    },
}


def serve(client):
    try:
        with client, client.makefile("r", encoding="utf-8") as lines:
            for line in lines:
                words = line.split()
                if words[:1] == ["subscribe"] and words[1:2] and words[1] in FRAMES:
                    client.sendall((json.dumps(FRAMES[words[1]]) + "\n").encode())
                elif words[:1] == ["call"]:
                    print("CALL", words[1], flush=True)
    except ConnectionError:
        pass  # the bar was closed


server = socket.socket(socket.AF_UNIX)
server.bind(sys.argv[1])
server.listen()
while True:
    threading.Thread(target=serve, args=(server.accept()[0],), daemon=True).start()
