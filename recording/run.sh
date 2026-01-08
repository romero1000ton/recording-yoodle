#!/bin/bash

echo "--- 1. Clean and config privileges---"
pkill -9 -f 'chrome|Xvfb|fluxbox|pipewire|wireplumber|dbus|portal' || true
rm -rf /tmp/.X11-unix/X99 /tmp/remote-wayland/* /run/user/0/dbus-1 || true
rm -f /var/run/dbus/pid || true
rm -f /run/dbus/pid || true
rm -f /tmp/.X99-lock || true
rm -rf /tmp/.X11-unix/X99 || true

# Admin config
export USER=root
export HOME=/root
export XDG_RUNTIME_DIR=/run/user/0
mkdir -p $XDG_RUNTIME_DIR
chmod 700 $XDG_RUNTIME_DIR

echo "--- 2. Graphics and bus system ---"
mkdir -p /var/run/dbus
dbus-daemon --system --fork || true
export $(dbus-launch)
rm -f $XDG_RUNTIME_DIR/pulse/native || true

echo "--- 3. Start Xvfb ---"
Xvfb :99 -screen 0 1280x720x24 -ac +extension GLX +render -noreset &
sleep 3
export DISPLAY=:99

echo "--- 4. Start fluxbox"
fluxbox &
sleep 2

echo "--- 5. PipeWire Stack (Virtual Audio) ---"
mkdir -p /etc/wireplumber/wireplumber.conf.d/
echo "wireplumber.profiles = { main = { bluetooth = disabled } }" > /etc/wireplumber/wireplumber.conf.d/disable-bluetooth.conf
pipewire &
sleep 2
pipewire-pulse &
sleep 2
wireplumber &
sleep 4

echo "6. Loading virtual Sink (Virtual Microphone)..."
pactl load-module module-null-sink sink_name=Virtual_Sink sink_properties=device.description=Virtual_Sink
pw-loopback \
  --capture-props='node.target="Virtual_Sink"' \
  --playback-props='node.name="Virtual_Source" media.class="Audio/Source" node.description="Virtual_Mic"' &
sleep 3

echo "--- 7. Video portals (XDG) ---"
dbus-run-session -- /usr/libexec/xdg-desktop-portal -r &
sleep 2
dbus-run-session -- /usr/libexec/xdg-desktop-portal-gtk -r &
sleep 4

echo "8. Default value setting"
pactl set-default-sink Virtual_Sink || echo "⚠️ Aún no se reconoce el Sink"
pactl set-default-source Virtual_Source || true
pactl set-source-mute Virtual_Source 0 || true
pactl set-source-volume Virtual_Source 100% || true

echo "--- 9. Devices verifications ---"
pactl list sources short | grep "Virtual"

node script.js