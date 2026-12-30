FROM alpine:3.25

RUN apk add --no-cache \
    firefox=161.0.1-r0 \
    bash=5.3.9-r2 \
    curl=8.24.0-r0 \
    xvfb=21.1.26-r0 \
    x11vnc=0.9.17-r1 \
    shadow=4.20.5-r0 \
    font-noto=2026.12.01-r0 \
    xdpyinfo=1.4.0-r0 \
    && useradd -l -m -u 1001 -s /bin/bash appuser

COPY --chmod=0755 entrypoint.sh /usr/local/bin/entrypoint.sh

USER appuser

WORKDIR /home/appuser

EXPOSE 5900

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]