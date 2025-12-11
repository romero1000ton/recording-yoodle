#!/bin/bash
set -xeo pipefail

# Start audio sever
pulseaudio --start

# Virtual display
Xvfb :99 -screen 0 ${RECORDING_SCREEN_WIDTH}x${RECORDING_SCREEN_HEIGHT}x24 &

# Export chrome display
export DISPLAY=:99

# Run script
node script.js
