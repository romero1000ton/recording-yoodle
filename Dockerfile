FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# System dependencies
RUN apt-get update && apt-get install -y \
    curl gnupg xvfb xdotool unzip wget fluxbox dbus-x11 \
    pipewire pipewire-pulse wireplumber \
    pulseaudio-utils \
    xdg-desktop-portal xdg-desktop-portal-gtk \
    libasound2 libnss3 libxss1 libatk-bridge2.0-0 libgtk-3-0 \
    fonts-liberation libgbm1 libasound2-plugins \
    && apt-get clean && rm -rf /var/lib/apt/lists/*

# Node.js 18
RUN curl -fsSL https://deb.nodesource.com/setup_18.x | bash - \
    && apt-get install -y nodejs

# Google Chrome Stable
RUN wget -q https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb && \
    apt-get install -y ./google-chrome-stable_current_amd64.deb && \
    rm google-chrome-stable_current_amd64.deb

WORKDIR /recording

# Node dependencies
COPY recording/package*.json ./
RUN npm install

COPY recording/ .

# D-Bus permitions required
RUN mkdir -p /tmp/remote-wayland && chmod 700 /tmp/remote-wayland
RUN chmod +x /recording/run.sh

ENV DISPLAY=:99
ENV XDG_RUNTIME_DIR=/tmp/remote-wayland

ENTRYPOINT ["/recording/run.sh"]