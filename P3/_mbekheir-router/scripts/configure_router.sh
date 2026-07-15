#!/bin/sh
# Saved Information Context: Code comments are written in English.
set -eu

###############################################################################
# Configuration & Environment Variables
###############################################################################
# LOOPBACK_IP: The unique Loopback address used for OSPF/BGP peering (e.g., 1.1.1.2/32)
# VNI: VXLAN Network Identifier (Defaults to 10)
# DSTPORT: IANA standard VXLAN port (Defaults to 4789)

: "${LOOPBACK_IP:?LOOPBACK_IP variable must be set}"
VNI="${VNI:-10}"
DSTPORT="${DSTPORT:-4789}"

LOOPBACK_RAW=$(echo "$LOOPBACK_IP" | cut -d'/' -f1)

###############################################################################
# Safe Interface Check (Max 5 attempts to prevent infinite lock)
###############################################################################
echo "[INFO] Checking network interfaces..."
attempts=0
while [ $attempts -lt 5 ]; do
    if ip link show eth0 >/dev/null 2>&1; then
        echo "[INFO] Network interfaces are ready!"
        break
    fi
    attempts=$((attempts + 1))
    sleep 1
done

###############################################################################
# Underlay & Loopback Configuration
###############################################################################
echo "[INFO] Configuring Loopback interface for routing protocol..."
ip addr add "$LOOPBACK_IP" dev lo || true

# Bring up physical interfaces connected to the core/hosts
ip link set eth0 up || true
ip link set eth1 up || true
ip link set eth2 up || true

###############################################################################
# Bridge Configuration (Layer 2 Virtual Switch)
###############################################################################
# Only create the bridge if eth1 exists (hosts are connected via eth1 or higher)
if ip link show eth1 >/dev/null 2>&1; then
    echo "[INFO] Creating software bridge interface..."
    ip link del br0 2>/dev/null || true
    ip link add br0 type bridge
    ip link set br0 up
    ip link set eth1 master br0
fi

###############################################################################
# VXLAN EVPN Overlay Configuration (No static remote, handled by BGP)
###############################################################################
if ip link show eth1 >/dev/null 2>&1; then
    echo "[INFO] Building EVPN VXLAN core interface..."
    ip link del vxlan10 2>/dev/null || true
    
    # Notice: no remote IP, no multicast group specified here!
    ip link add vxlan10 \
        type vxlan \
        id "$VNI" \
        local "$LOOPBACK_RAW" \
        dstport "$DSTPORT"

    ip link set dev vxlan10 up
    ip link set vxlan10 master br0
fi

echo "[INFO] Starting FRRouting services..."
/usr/lib/frr/frrinit.sh start

echo "[INFO] Initialization complete. Dropping to standard shell."
exec /bin/bash