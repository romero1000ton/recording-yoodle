#!/bin/bash
set -xeo pipefail

BROWSER_URL="${MEETING_URL}"
SCREEN_WIDTH=${RECORDING_SCREEN_WIDTH:-'1280'}
SCREEN_HEIGHT=${RECORDING_SCREEN_HEIGHT:-'720'}
SCREEN_RESOLUTION=${SCREEN_WIDTH}x${SCREEN_HEIGHT}
COLOR_DEPTH=24
X_SERVER_NUM=1

# Virtual audio
pulseaudio -D --exit-idle-time=-1
pacmd load-module module-virtual-sink sink_name=v1
pacmd set-default-sink v1
pacmd set-default-source v1.monitor

# Virtual Display
Xvfb :${X_SERVER_NUM} -ac -screen 0 ${SCREEN_RESOLUTION}x${COLOR_DEPTH} > /dev/null 2>&1 &
export DISPLAY=:${X_SERVER_NUM}.0
sleep 0.5

# Launch Chrome pointing to meeting URL
google-chrome \
  --no-sandbox \
  --disable-infobars \
  --autoplay-policy=no-user-gesture-required \
  --use-fake-ui-for-media-stream \
  --disable-notifications \
  --disable-extensions \
  --disable-popup-blocking \
  --window-size=${SCREEN_WIDTH},${SCREEN_HEIGHT} \
  --kiosk \
  "${BROWSER_URL}" \
  &
sleep 0.5
xdotool mousemove 1 1 click 1