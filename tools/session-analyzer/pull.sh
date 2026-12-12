#!/usr/bin/env bash
#
# pull.sh — copy DEV-MODE typing-session recordings off a connected device.
#
# Recordings live in the shared App Group's Documents/sessions/.
# Everyday capture does not mirror them into the containing app's domain.
# We pull them into ./sessions/ next to analyze.py.
#
# Requires: Xcode 15+ (`xcrun devicectl`), a device paired & unlocked, and the
# app (is.solberg.lyklabord) installed. Simulator note: for the Simulator use
#   xcrun simctl get_app_container booted is.solberg.lyklabord data
# then copy Documents/sessions from there — devicectl is device-only.
#
# Usage:
#   ./pull.sh                 # auto-pick the first connected device
#   ./pull.sh <device-udid>   # target a specific device
#
set -euo pipefail

APP_GROUP_ID="group.is.solberg.lyklabord"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DEST="${SCRIPT_DIR}/sessions"
# Path INSIDE the shared container (appGroupDataContainer domain root is the
# container; sessions live under Documents/).
SRC="Documents/sessions"

mkdir -p "${DEST}"

DEVICE="${1:-}"
if [[ -z "${DEVICE}" ]]; then
  echo "No device UDID passed; discovering connected devices…" >&2
  # JSON avoids column/name/UDID formatting changes and ignores simulators.
  DEVICE="$(xcrun devicectl list devices --json-output - 2>/dev/null \
    | python3 -c 'import json, sys
devices = json.load(sys.stdin)["result"]["devices"]
for device in devices:
    properties = device.get("properties", {})
    hardware = properties.get("hardware", device.get("hardwareProperties", {}))
    connection = properties.get("connection", device.get("connectionProperties", {}))
    if hardware.get("reality") == "physical" and connection.get("pairingState") == "paired":
        print(device["identifier"])
        break')"
  if [[ -z "${DEVICE}" ]]; then
    echo "ERROR: could not auto-detect a device. Pass a UDID explicitly:" >&2
    echo "  xcrun devicectl list devices" >&2
    echo "  ./pull.sh <device-udid>" >&2
    exit 1
  fi
  echo "Using device: ${DEVICE}" >&2
fi

echo "Pulling ${SRC} from ${APP_GROUP_ID} → ${DEST}" >&2
xcrun devicectl device copy from \
  --device "${DEVICE}" \
  --domain-type appGroupDataContainer \
  --domain-identifier "${APP_GROUP_ID}" \
  --source "${SRC}" \
  --destination "${DEST}"

echo "Done. Analyze with:" >&2
echo "  python3 ${SCRIPT_DIR}/analyze.py ${DEST}" >&2
