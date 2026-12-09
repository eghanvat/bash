#!/usr/bin/env bash
TARGET_MAC="16:21:10:6B:C5:0D"
TIMEOUT=30

systemctl --user restart wireplumber pipewire pipewire-pulse
sudo systemctl restart bluetooth
sudo rfkill unblock bluetooth

bluetoothctl power on
echo 'powered on'
bluetoothctl remove TARGET_MAC
echo "$TARGET_MAC removed"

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
    bluetoothctl trust "$TARGET_MAC" >/dev/null
    echo "Trusted $TARGET_MAC"
    bluetoothctl connect "$TARGET_MAC"
    echo "Connected to $TARGET_MAC"
    exit $?
  fi
  sleep 1
done

echo "Timed out after ${TIMEOUT}s: $TARGET_MAC not found."
exit 1

bluetoothctl connect 16:21:10:6B:C5:0D
