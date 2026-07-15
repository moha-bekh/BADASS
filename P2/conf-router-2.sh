#!/bin/sh

# Step 1: Configure the Underlay physical interface
ip addr add 10.1.1.2/30 dev eth0
ip link set dev eth0 up

# Step 2: Create the Software Bridge (br0)
ip link add name br0 type bridge
ip link set dev br0 up

# Step 3: Attach the local host interface to the bridge
ip link set eth1 master br0
ip link set dev eth1 up

# Step 4: Create the VXLAN interface using VNI 10
# Note that we use our local IP (10.1.1.2) but join the exact SAME multicast group

# Static
# ip link add vxlan10 type vxlan id 10 dev eth0 local 10.1.1.2 remote 10.1.1.1 dstport 4789

# Multicast
ip link add vxlan10 type vxlan id 10 dev eth0 local 10.1.1.2 group 239.1.1.1 dstport 4789

ip link set dev vxlan10 up

# Step 5: Attach the VXLAN tunnel interface to the bridge
ip link set vxlan10 master br0

# Delete the existing multicast VXLAN interface
# ip link del vxlan10