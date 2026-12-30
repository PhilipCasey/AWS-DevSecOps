#!/bin/bash

set -euo pipefail

# Require a VNC password from Secrets Manager
: "${VNC_PASSWORD:?VNC_PASSWORD must be supplied}"

if [[ ${#VNC_PASSWORD} -ne 8 ]]; then
    echo "ERROR: VNC password must be eight characters."
    exit 1
fi

# Restrict permissions on newly created files
umask 077

PASSWORD_FILE=$(mktemp)

printf '%s\n' "$VNC_PASSWORD" > "$PASSWORD_FILE"

# Prevent child processes from inheriting the password
unset VNC_PASSWORD

XVFB_PID=""
VNC_PID=""
FIREFOX_PID=""

# Clean up processes when the container stops
cleanup() {
    for PID in "$FIREFOX_PID" "$VNC_PID" "$XVFB_PID"; do
        if [[ -n "$PID" ]]; then
            kill "$PID" 2>/dev/null || true
        fi
    done

    rm -f "$PASSWORD_FILE"
    wait || true
}

trap cleanup EXIT
trap 'exit 0' SIGTERM SIGINT

# Start the virtual X display
export DISPLAY=:0

echo "Starting Xvfb..."

Xvfb "$DISPLAY" \
    -screen 0 1024x768x24 \
    -nolisten tcp \
    -ac &

XVFB_PID=$!

# Wait until the X display is ready
for ((ATTEMPT=0; ATTEMPT<50; ATTEMPT++)); do
    if xdpyinfo -display "$DISPLAY" >/dev/null 2>&1; then
        break
    fi

    kill -0 "$XVFB_PID" 2>/dev/null || exit 1
    sleep 0.2
done

if ! xdpyinfo -display "$DISPLAY" >/dev/null 2>&1; then
    echo "ERROR: Xvfb failed to initialize."
    exit 1
fi

# Start the authenticated VNC server
echo "Starting x11vnc..."

x11vnc \
    -display "$DISPLAY" \
    -forever \
    -shared \
    -localhost \
    -rfbport 5900 \
    -passwdfile "rm:$PASSWORD_FILE" &

VNC_PID=$!

# Verify that VNC is listening
VNC_READY=false

for ((ATTEMPT=0; ATTEMPT<50; ATTEMPT++)); do
    if ( : </dev/tcp/127.0.0.1/5900 ) 2>/dev/null; then
        VNC_READY=true
        break
    fi

    kill -0 "$VNC_PID" 2>/dev/null || exit 1
    sleep 0.2
done

if [[ "$VNC_READY" != true ]]; then
    echo "ERROR: VNC failed to initialize."
    exit 1
fi

# Start and monitor Firefox
while true; do

    echo "Starting Firefox..."

    firefox &
    FIREFOX_PID=$!

    while kill -0 "$FIREFOX_PID" 2>/dev/null; do

        if ! kill -0 "$XVFB_PID" 2>/dev/null ||
           ! kill -0 "$VNC_PID" 2>/dev/null; then
            echo "ERROR: Xvfb or VNC stopped unexpectedly."
            exit 1
        fi

        sleep 1
    done

    EXIT_CODE=0
    wait "$FIREFOX_PID" || EXIT_CODE=$?
    FIREFOX_PID=""

    if [[ "$EXIT_CODE" -ne 0 ]]; then
        echo "ERROR: Firefox exited with code $EXIT_CODE."
        exit "$EXIT_CODE"
    fi

    echo "Firefox closed normally. Restarting..."
    sleep 2

done