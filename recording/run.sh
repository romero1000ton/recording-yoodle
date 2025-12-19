#!/bin/bash
set -xe

# 1. LIMPIEZA PROFUNDA
pkill -9 -f "chrome|Xvfb|fluxbox|pipewire|wireplumber|dbus-daemon|portal|pulseaudio" || true
umount -l /tmp/remote-wayland/doc 2>/dev/null || true
umount -l /tmp/remote-wayland 2>/dev/null || true
rm -rf /tmp/.X11-unix/X99 /tmp/dbus-* /root/.config/pulse || true

# 2. DIRECTORIO DE RUNTIME (ROOT)
export XDG_RUNTIME_DIR=/tmp/remote-wayland
mkdir -p $XDG_RUNTIME_DIR
chown -R root:root $XDG_RUNTIME_DIR
chmod 700 $XDG_RUNTIME_DIR
sleep 2

# 3. DISPLAY VIRTUAL
Xvfb :99 -screen 0 1280x720x24 -ac +extension GLX +render -noreset &
export DISPLAY=:99
sleep 2
fluxbox &
sleep 2

# 4. AUDIO (ROOT - STABLE)
export PIPEWIRE_RUNTIME_DIR=$XDG_RUNTIME_DIR
export PULSE_RUNTIME_DIR=$XDG_RUNTIME_DIR
# Usamos eval para asegurar que las variables de DBUS se exporten al shell actual
eval $(dbus-launch --sh-syntax)
export DBUS_SESSION_BUS_ADDRESS

pipewire &
sleep 2
pipewire-pulse &
sleep 2
wireplumber &
sleep 4

# Esperar servidor de audio
for i in {1..10}; do
  if pactl info > /dev/null 2>&1; then break; fi
  sleep 1
done

# A. Crear Sink
pactl load-module module-null-sink sink_name=Virtual_Sink sink_properties=device.description=Virtual_Sink || true
sleep 2
pactl set-default-sink Virtual_Sink

# B. Crear Fuente Virtual
MONITOR_NAME=$(pactl list sources short | grep "Virtual_Sink.monitor" | awk '{print $2}' | head -n 1)
[ -z "$MONITOR_NAME" ] && MONITOR_NAME="Virtual_Sink.monitor"

pactl load-module module-virtual-source source_name=Virtual_Source master="$MONITOR_NAME" || true

# C. REINTENTO DINÁMICO (Soluciona el "No such entity")
echo "Esperando a que Virtual_Source sea reconocido..."
for i in {1..15}; do
  # Buscamos por nombre parcial ya que PipeWire a veces lo renombra internamente
  REAL_SOURCE=$(pactl list sources short | grep "Virtual_Source" | awk '{print $2}' | head -n 1)
  if [ ! -z "$REAL_SOURCE" ]; then
    pactl set-default-source "$REAL_SOURCE"
    echo "Audio configurado exitosamente en: $REAL_SOURCE"
    break
  fi
  sleep 1
done

# 5. PORTALES (FIX PARA VIDEO NOTREADABLE)
export XDG_CURRENT_DESKTOP=GNOME
mkdir -p /root/.config
# Agregamos todas las implementaciones posibles para GTK
echo -e "[preferred]\ndefault=gtk\norg.freedesktop.impl.portal.ScreenCast=gtk\norg.freedesktop.impl.portal.Screenshot=gtk" > /root/.config/portals.conf

pkill -9 -f xdg-desktop-portal || true
/usr/libexec/xdg-desktop-portal -r &
sleep 2
/usr/libexec/xdg-desktop-portal-gtk -r &
sleep 5

# 6. EJECUCIÓN
mount -o remount,size=2G /dev/shm || true
# Aseguramos que Node herede el bus de DBUS y el Display
node script.js