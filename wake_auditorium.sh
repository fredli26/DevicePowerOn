#!/bin/bash
# Wake-on-LAN for NLEC Auditorium devices
# Reads device list from devices.json in the same directory

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
DEVICES_FILE="$SCRIPT_DIR/devices.json"

if [[ ! -f "$DEVICES_FILE" ]]; then
    echo "Error: $DEVICES_FILE not found"
    exit 1
fi

send_wol() {
    local mac="$1"
    if command -v wakeonlan &>/dev/null; then
        wakeonlan "$mac"
    elif command -v wol &>/dev/null; then
        wol "$mac"
    else
        python3 - "$mac" <<'EOF'
import socket, sys

mac = sys.argv[1].replace(":", "")
magic = bytes.fromhex("F" * 12 + mac * 16)

with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
    s.setsockopt(socket.SOL_SOCKET, socket.SO_BROADCAST, 1)
    s.sendto(magic, ("192.168.1.255", 9))
EOF
    fi
}

while IFS="|" read -r name mac; do
    echo "Waking $name ($mac)..."
    send_wol "$mac"
done < <(python3 - "$DEVICES_FILE" <<'EOF'
import json, sys

with open(sys.argv[1]) as f:
    data = json.load(f)

for d in data["devices"]:
    print(f"{d['name']}|{d['mac']}")
EOF
)
