#!/bin/sh
# -------------------------------------------------------------------------
# Network Configuration for Host _mbekheir-host-1
# Project: BADASS - Part 2 (VXLAN Client)
# Language: English Comments
# -------------------------------------------------------------------------

# Ensure the loopback interface is active
ip link set dev lo up

# Assign an IP address inside the virtual Layer 2 domain (VNI 10)
ip addr add 20.1.1.1/24 dev eth0
ip link set dev eth0 up