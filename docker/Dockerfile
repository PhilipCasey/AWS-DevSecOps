FROM alpine:3.18

RUN apk add --no-cache \
    firefox \
    bash \
    curl \
    xvfb \
    x11vnc \
    shadow

RUN useradd -l -m -u 1001 -s /bin/bash appuser
USER appuser
WORKDIR /home/appuser

EXPOSE 5900

CMD [ "bash","-c", "Xvfb :0 -screen 0 1024x768x24 -ac & until [ -e /tmp/.X11-unix/X0 ]; do sleep 0.1; done; export DISPLAY=:0; x11vnc -display :0 -forever -nopw -shared -bg; exec firefox" ]