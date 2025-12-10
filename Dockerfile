FROM ubuntu:20.04

ENV DEBIAN_FRONTEND noninteractive

#Basic dependencies install
RUN apt-get update && \
	apt-get install -y curl gnupg pulseaudio xvfb xdotool unzip wget && \
	apt-get upgrade -y

#Chrome install
RUN wget https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb && \
    apt-get install -y ./google-chrome-stable_current_amd64.deb && \
    rm google-chrome-stable_current_amd64.deb

#Copy autostart script
COPY /recording/run.sh /recording/run.sh
WORKDIR /recording
RUN chmod +x /recording/run.sh

ENTRYPOINT ["/recording/run.sh"]