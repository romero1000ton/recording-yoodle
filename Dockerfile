FROM ubuntu:20.04

ENV DEBIAN_FRONTEND=noninteractive

# Basic dependencies
RUN apt-get update && \
    apt-get install -y \
    curl gnupg pulseaudio xvfb xdotool unzip wget \
    fonts-liberation libasound2 libnss3 libxss1 libappindicator3-1 libatk-bridge2.0-0 libgtk-3-0 && \
    apt-get upgrade -y

# Install Chrome
RUN wget https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb && \
    apt-get install -y ./google-chrome-stable_current_amd64.deb && \
    rm google-chrome-stable_current_amd64.deb

# Copy scripts
COPY /recording /recording
WORKDIR /recording
RUN chmod +x /recording/run.sh

ENTRYPOINT ["/recording/run.sh"]