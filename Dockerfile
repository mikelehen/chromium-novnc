FROM debian:bookworm-slim

COPY --from=ghcr.io/blaxel-ai/sandbox:develop /sandbox-api /usr/local/bin/sandbox-api

# Install dependencies
RUN apt-get update && apt-get install -y --no-install-recommends \
    # X server and display
    xvfb \
    x11vnc \
    x11-xserver-utils \
    dbus-x11 \
    # noVNC for HTML5 remote desktop
    novnc \
    websockify \
    # Window manager (lightweight)
    openbox \
    # Chromium browser
    chromium \
    chromium-sandbox \
    # Audio libraries (required by Chromium even with audio disabled)
    pulseaudio \
    libasound2 \
    # Utilities
    procps \
    curl \
    ca-certificates \
    fonts-liberation \
    fonts-noto-color-emoji \
    fonts-dejavu-core \
    && rm -rf /var/lib/apt/lists/*

# Create Chrome policy directories
RUN mkdir -p /etc/chromium/policies/managed /etc/chromium/policies/recommended && \
    chmod 755 /etc/chromium/policies/managed /etc/chromium/policies/recommended

# Create D-Bus directory and fake socket to prevent connection errors (needed for Unikraft)
RUN mkdir -p /var/run/dbus && \
    touch /var/run/dbus/system_bus_socket && \
    chmod 666 /var/run/dbus/system_bus_socket

# Copy configuration files
COPY entrypoint.sh /entrypoint.sh
COPY openbox-rc.xml /etc/xdg/openbox/rc.xml

RUN chmod +x /entrypoint.sh

# Set environment variables
ENV DISPLAY=:99
ENV XDG_RUNTIME_DIR=/run/user/0

# Expose ports:
# - 8080: sandbox-api
# - 6080: noVNC HTML5 client
# - 9222: CDP direct
EXPOSE 8080 6080 9222

ENTRYPOINT ["/entrypoint.sh"]
