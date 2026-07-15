#!/bin/sh

# Step 1: Configure the Underlay physical interface facing the other router
# This interface allows communication between VTEPs
ip addr add 10.1.1.1/30 dev eth0
ip link set dev eth0 up

# Step 2: Create the Software Bridge (br0)
# Act as a virtual Layer 2 switch inside the router
ip link add name br0 type bridge
ip link set dev br0 up

# Step 3: Attach the local host interface to the bridge
# This brings the client host traffic into our local switch
ip link set eth1 master br0
ip link set dev eth1 up

# Step 4: Create the VXLAN interface using VNI 10
# - id 10: Mandatory VXLAN network identifier
# - dev eth0: Outgoing physical interface for encapsulation
# - local 10.1.1.1: Source IP of this VTEP
# - group 239.1.1.1: Multicast group address used to dynamically flood BUM traffic
# - dstport 4789: Standard IANA port for VXLAN

# Static
# ip link add vxlan10 type vxlan id 10 dev eth0 local 10.1.1.1 remote 10.1.1.2 dstport 4789

# Multicast
ip link add vxlan10 type vxlan id 10 dev eth0 local 10.1.1.1 group 239.1.1.1 dstport 4789

ip link set dev vxlan10 up

# Step 5: Attach the VXLAN tunnel interface to the bridge
# This links our local switch domain to the remote switch domain over Layer 3
ip link set vxlan10 master br0

# Delete the static VXLAN interface
# ip link del vxlan10