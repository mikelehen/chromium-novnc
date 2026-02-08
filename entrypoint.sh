#!/bin/bash
set -e

# Create runtime directories
mkdir -p /run/user/0
chmod 700 /run/user/0

# Create chromium data directory
mkdir -p /root/.config/chromium
mkdir -p /root/.cache/fontconfig

# Function to wait for X display to be ready
wait_for_display() {
    local display=$1
    local socket="/tmp/.X11-unix/X${display#:}"
    local max_attempts=50
    local attempt=0
    while [ ! -S "$socket" ] && [ $attempt -lt $max_attempts ]; do
        sleep 0.1
        attempt=$((attempt + 1))
    done
    [ -S "$socket" ]
}

# Start Xvfb
Xvfb :99 -screen 0 1920x1080x24 -ac +extension GLX +render -noreset &
XVFB_PID=$!

# Wait for display socket to exist
if ! wait_for_display ":99"; then
    echo "Failed to start Xvfb - display socket not created"
    exit 1
fi
echo "Xvfb ready on display :99"

# Start openbox window manager
DISPLAY=:99 /usr/bin/openbox &

# Start Chromium
CHROMIUM_BIN="/usr/lib/chromium/chromium"
[ ! -x "$CHROMIUM_BIN" ] && CHROMIUM_BIN="/usr/bin/chromium"
echo "Starting Chromium: $CHROMIUM_BIN"
DISPLAY=:99 $CHROMIUM_BIN \
    --no-sandbox \
    --disable-gpu \
    --disable-software-rasterizer \
    --disable-dev-shm-usage \
    --remote-debugging-address=0.0.0.0 \
    --remote-debugging-port=9222 \
    --user-data-dir=/root/.config/chromium \
    --remote-allow-origins=* \
    --disable-background-networking \
    --disable-default-apps \
    --disable-extensions \
    --disable-sync \
    --disable-translate \
    --no-first-run \
    --start-maximized \
    --memory-pressure-off \
    --allow-insecure-localhost \
    --disable-features=VizNetworkService,VizDisplayCompositor,TranslateUI \
    --mute-audio \
    --disable-audio-output \
    --use-fake-device-for-media-stream \
    --disable-setuid-sandbox \
    --disable-breakpad \
    --disable-crash-reporter &
CHROMIUM_PID=$!

# sandbox-api crashes under QEMU on ARM Mac - skip from wait for local testing
/usr/local/bin/sandbox-api &

x11vnc -display :99 -nopw -listen 127.0.0.1 -xkb -ncache 10 -ncache_cr -forever -shared -rfbport 5900 &
X11VNC_PID=$!

websockify --web=/usr/share/novnc/ 6080 127.0.0.1:5900 &
NOVNC_PID=$!

echo "Browser sandbox ready!"

# Wait for any process to exit
wait -n $XVFB_PID $NOVNC_PID $CHROMIUM_PID
exit $?
