#!/bin/sh
# Saved Information Context: Code comments are written in English.
set -eu

: "${LOCAL_IP:?LOCAL_IP variable must be set}"
REMOTE_IP="${REMOTE_IP:-}"
GROUP="${GROUP:-}"
VNI="${VNI:-10}"
DSTPORT="${DSTPORT:-4789}"

LOCAL_RAW=$(echo "$LOCAL_IP" | cut -d'/' -f1)

###############################################################################
# Safe Interface Check (Max 5 attempts to prevent infinite lock)
###############################################################################
echo "[INFO] Checking network interfaces..."
attempts=0

while [ $attempts -lt 5 ]; do
    if ip link show eth0 >/dev/null 2>&1 && ip link show eth1 >/dev/null 2>&1; then
        echo "[INFO] eth0 and eth1 are ready!"
        break
    fi
    attempts=$((attempts + 1))
    echo "[WARNING] Interfaces not ready yet (Attempt $attempts/5). Found interfaces:"
    ip -br link
    sleep 1
done

if [ $attempts -eq 5 ]; then
    echo "[ERROR] eth0 or eth1 missing after 5 seconds. Dropping to emergency shell for debug."
    echo "Current interfaces configuration:"
    ip -br link
    # Start FRR anyway and exit loop to give user the console
    /usr/lib/frr/frrinit.sh start || true
    exec /bin/bash
fi

###############################################################################
# Underlay Configuration
###############################################################################
echo "[INFO] Configuring physical underlay interface..."
ip addr flush dev eth0 || true
ip addr add "$LOCAL_IP" dev eth0
ip link set eth0 up
ip link set eth1 up

###############################################################################
# Bridge Configuration
###############################################################################
echo "[INFO] Creating software bridge interface..."
ip link del br0 2>/dev/null || true
ip link add br0 type bridge
ip link set br0 up
ip link set eth1 master br0

###############################################################################
# VXLAN Overlay Configuration
###############################################################################
echo "[INFO] Building VXLAN overlay interface..."
ip link del vxlan10 2>/dev/null || true

if [ -n "$GROUP" ]; then
    echo "[INFO] Dynamic Multicast Mode selected using group $GROUP"
    ip link add vxlan10 type vxlan id "$VNI" dev eth0 local "$LOCAL_RAW" group "$GROUP" dstport "$DSTPORT"
else
    echo "[INFO] Static Unicast Mode selected targeting peer $REMOTE_IP"
    REMOTE_RAW=$(echo "$REMOTE_IP" | cut -d'/' -f1)
    ip link add vxlan10 type vxlan id "$VNI" dev eth0 local "$LOCAL_RAW" remote "$REMOTE_RAW" dstport "$DSTPORT"
fi

ip link set dev vxlan10 up
ip link set vxlan10 master br0

echo "==================== POST-BOOT INVENTORY ===================="
ip addr show dev eth0
brctl show br0
echo "============================================================="

echo "[INFO] Starting FRRouting services..."
/usr/lib/frr/frrinit.sh start

echo "[INFO] Initialization complete. Dropping to standard shell."
exec /bin/bash