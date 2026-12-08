#!/usr/bin/env bash
TARGET_MAC="16:21:10:6B:C5:0D"
TIMEOUT=30

systemctl --user restart wireplumber pipewire pipewire-pulse


bluetoothctl power on
bluetoothctl remove TARGET_MAC

# Start scanning in the background for up to TIMEOUT seconds
bluetoothctl --timeout "$TIMEOUT" scan on >/dev/null 2>&1 &
SCAN_PID=$!

# Ensure background scan stops if the script is interrupted
trap 'kill "$SCAN_PID" 2>/dev/null' EXIT

echo "Scanning for $TARGET_MAC..."

while kill -0 "$SCAN_PID" 2>/dev/null; do
    # Check if the MAC has been discovered
    if bluetoothctl devices | grep -qi "$TARGET_MAC"; then
        echo "Found $TARGET_MAC. Connecting..."
        kill "$SCAN_PID" 2>/dev/null
        
        # Trust and connect
        bluetoothctl pair 16:21:10:6B:C5:0D
        bluetoothctl trust "$TARGET_MAC" >/dev/null
        bluetoothctl connect "$TARGET_MAC"
        exit $?
    fi
    sleep 1
done

echo "Timed out after ${TIMEOUT}s: $TARGET_MAC not found."
exit 1

bluetoothctl connect 16:21:10:6B:C5:0D
