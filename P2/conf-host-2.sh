#!/bin/sh
# -------------------------------------------------------------------------
# Network Configuration for Host _mbekheir-host-2
# Project: BADASS - Part 2 (VXLAN Client)
# Language: English Comments
# -------------------------------------------------------------------------

# Ensure the loopback interface is active
ip link set dev lo up

# Assign an IP address in the SAME subnet as host 1
ip addr add 20.1.1.2/24 dev eth0
ip link set dev eth0 up