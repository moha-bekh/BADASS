#!/bin/sh
# Saved Information Context: Code comments are written in English.
set -eu

###############################################################################
# Configuration & Environment Variables (Passed via GNS3 Node Settings)
###############################################################################
# ROUTER_ROLE: 'spine' or 'leaf'
# LOOPBACK_IP: The loopback IP address (e.g., 1.1.1.1/32)
# VNI: VXLAN Network Identifier (Defaults to 10, only used on Leaf)
# DSTPORT: VXLAN UDP Port (Defaults to 4789, only used on Leaf)

: "${ROUTER_ROLE:?ROUTER_ROLE variable must be set (spine or leaf)}"
: "${LOOPBACK_IP:?LOOPBACK_IP variable must be set}"
VNI="${VNI:-10}"
DSTPORT="${DSTPORT:-4789}"

LOOPBACK_RAW=$(echo "$LOOPBACK_IP" | cut -d'/' -f1)

###############################################################################
# Underlay & Interface Bootstrap
###############################################################################
echo "[INFO] Configuring Loopback and physical interfaces..."
ip addr add "$LOOPBACK_IP" dev lo || true
ip link set eth0 up || true
ip link set eth1 up || true
ip link set eth2 up || true

# Assign the loopback IP to eth0 for OSPF Unnumbered peering identity
ip addr add "$LOOPBACK_IP" dev eth0 || true

# Flush IPTables to prevent silent packet drops (OSPF/VXLAN)
echo "[INFO] Flushing iptables firewall..."
iptables -F || true
iptables -X || true
iptables -P INPUT ACCEPT || true
iptables -P FORWARD ACCEPT || true
iptables -P OUTPUT ACCEPT || true

###############################################################################
# Role-Specific Linux Network Setup
###############################################################################

if [ "$ROUTER_ROLE" = "spine" ]; then
    echo "[INFO] Running in SPINE mode..."
    
    # Ensure L2 interfaces are cleared on the Spine
    ip link set eth1 nomaster 2>/dev/null || true
    ip link delete br0 2>/dev/null || true
    ip link delete vxlan10 2>/dev/null || true

    # Assign loopback to eth1 for the connection to R3
    ip addr add "$LOOPBACK_IP" dev eth1 || true

		# Inject core transit routes to Leaf 1 (R2), Leaf 2 (R3), and Leaf 3 (R4)
    ip route add 1.1.1.2/32 dev eth0 2>/dev/null || true
    ip route add 1.1.1.3/32 dev eth1 2>/dev/null || true
    ip route add 1.1.1.4/32 dev eth2 2>/dev/null || true

elif [ "$ROUTER_ROLE" = "leaf" ]; then
    echo "[INFO] Running in LEAF mode..."

    # Inject bootstrap route to Spine
    ip route add 1.1.1.1/32 dev eth0 2>/dev/null || true

    # Create software bridge and join host interface
    ip link del br0 2>/dev/null || true
    ip link add br0 type bridge
    ip link set br0 up
    ip link set eth1 master br0

    # Create and join VXLAN interface
    ip link del vxlan10 2>/dev/null || true
    ip link add vxlan10 \
        type vxlan \
        id "$VNI" \
        local "$LOOPBACK_RAW" \
        dstport "$DSTPORT"
    ip link set dev vxlan10 up
    ip link set vxlan10 master br0

    # Optimize forwarding parameters on bridge ports
    bridge link set dev vxlan10 learning on || true
    bridge link set dev vxlan10 flood on || true
    bridge link set dev eth1 learning on || true
    bridge link set dev eth1 flood on || true

    # Disable bridge netfilter hooks to allow direct L2 forwarding
    sysctl -w net.bridge.bridge-nf-call-iptables=0 || true
    sysctl -w net.bridge.bridge-nf-call-arptables=0 || true

		# Add the essential onlink route to all other Leaves via Spine (1.1.1.1)
    if [ "$LOOPBACK_RAW" = "1.1.1.2" ]; then
        ip route add 1.1.1.3/32 via 1.1.1.1 dev eth0 onlink || true
        ip route add 1.1.1.4/32 via 1.1.1.1 dev eth0 onlink || true
    elif [ "$LOOPBACK_RAW" = "1.1.1.3" ]; then
        ip route add 1.1.1.2/32 via 1.1.1.1 dev eth0 onlink || true
        ip route add 1.1.1.4/32 via 1.1.1.1 dev eth0 onlink || true
    elif [ "$LOOPBACK_RAW" = "1.1.1.4" ]; then
        ip route add 1.1.1.2/32 via 1.1.1.1 dev eth0 onlink || true
        ip route add 1.1.1.3/32 via 1.1.1.1 dev eth0 onlink || true
    fi
fi

###############################################################################
# Start Routing Engine (Loads /etc/frr/frr.conf from persistent storage)
###############################################################################
echo "[INFO] Loading FRRouting daemons..."
sed -i 's/bgpd=no/bgpd=yes/g' /etc/frr/daemons || true
sed -i 's/ospfd=no/ospfd=yes/g' /etc/frr/daemons || true

echo "[INFO] Starting FRRouting services..."
/usr/lib/frr/frrinit.sh start

echo "[INFO] Initialization complete. Dropping to bash."
exec /bin/bash