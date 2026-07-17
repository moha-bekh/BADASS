#!/bin/sh
# Saved Information Context: Code comments are written in English.
set -eu

# HOST_IP: The IP address for this host (e.g., 20.1.1.1/24)
: "${HOST_IP:?HOST_IP variable must be set}"

echo "[INFO] Configuring Host interface..."
ip addr add "$HOST_IP" dev eth0
ip link set dev eth0 mtu 1400
ip link set dev eth0 up

echo "[INFO] Host initialization complete."
exec /bin/bash