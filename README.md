# BADASS — Bgp At Doors of Autonomous Systems is Simple

Welcome to **BADASS**, a comprehensive project focused on advanced network administration, virtualization, and modern routing architectures. This repository documents the implementation of a full network fabric from basic containerized routing to a modern Data Center fabric using **BGP-EVPN** over **VXLAN**.

---

## 🗺️ Project Roadmap & Navigation

The project is divided into three progressive modules. Each directory contains its own dedicated **README.md** with specific technical details, configuration scripts, and build instructions.

1.  **[Part 1: GNS3 & Docker](./P1/README.md)**
    * Custom Docker images for Alpine hosts and FRRouting (FRR) routers.
    * Base configuration of routing daemons (`zebra`, `bgpd`, `ospfd`, `isisd`).
2.  **[Part 2: VXLAN Overlay](./P2/README.md)**
    * Implementation of Layer 2 over Layer 3 tunneling (VXLAN).
    * Comparison between **Static Unicast** and **Dynamic Multicast** (Group-based) flooding.
3.  **[Part 3: BGP EVPN](./P3/README.md)**
    * Deployment of a **Spine-and-Leaf** (Clos) topology.
    * Automated control-plane using **Multiprotocol BGP (MP-BGP)** and **Route Reflection**.
    * Dynamic discovery of MAC addresses and Type 2/Type 3 route propagation.

---

## 📂 Global Repository Structure

```text
BADASS/
├── README.md               # Master index & Theoretical Defense Guide
├── P1/                     # Module 1: Infrastructure Foundations
│   ├── README.md           # P1 Specific Guide & Startup Configs
│   ├── _mbekheir-host/     # Alpine Host Docker context
│   ├── _mbekheir-router/   # FRR Router Docker context
│   ├── Makefile            # Build system for P1 images
│   └── P1.gns3project      # GNS3 Project Export
├── P2/                     # Module 2: VXLAN Tunnels
│   ├── README.md           # P2 Specific Guide & Bridge Setup
│   ├── _mbekheir-host/     # Docker context
│   ├── _mbekheir-router/   # VTEP Node Docker context
│   ├── Makefile            # Build system for P2 images
│   └── P2.gns3project      # GNS3 Project Export
└── P3/                     # Module 3: BGP EVPN Fabric
    ├── README.md           # P3 Specific Guide & RR/VTEP Automation
    ├── _mbekheir-host/     # Docker context
    ├── _mbekheir-router/   # Multi-role Router Docker context
    ├── Makefile            # Build system for P3 images
    └── P3.gns3project      # GNS3 Project Export
```

---

# 🎓 Peer-Evaluation Defense Guide

This section serves as your theoretical "Cheat Sheet" for the oral defense.

## 🏛️ General Concepts

### GNS3 Functioning
GNS3 is an **emulator** (not just a simulator). It uses the host's Linux kernel (via Docker or QEMU) to run real network operating systems. It manages virtual interfaces (veth pairs, taps) and bridges to create a realistic network topology.

### Layer 2 vs Layer 3
*   **Layer 2 (Data Link):** Uses **MAC addresses** for local delivery. Limited by broadcast domains and STP loops. Scalability is low.
*   **Layer 3 (Network):** Uses **IP addresses** for global routing. Uses protocols like OSPF/BGP to find paths. Scalability is high.

### Why BGP?
BGP is the only protocol capable of handling the scale of the Internet. In Data Centers, **iBGP** (with EVPN) is used because it provides a robust control plane to distribute MAC/IP reachability without the overhead of massive flooding.

---

## 🔬 Protocol Deep-Dive

### VXLAN (Virtual Extensible LAN)
*   **Encapsulation:** MAC-in-UDP (Port 4789).
*   **VNI:** 24-bit ID ($16.7$ million networks vs $4096$ for VLAN).
*   **VTEP:** The device that does the encap/decap (your Routers).

### EVPN (Ethernet VPN)
EVPN is the "intelligence" added to VXLAN. Instead of routers "guessing" where a MAC address is by flooding traffic, BGP **advertises** the MAC address location.
*   **Type 3 Route:** "I have VNI 10, let's build a tunnel." (Inclusive Multicast).
*   **Type 2 Route:** "Host A with MAC XX:XX is behind me." (MAC/IP Advertisement).

### Route Reflection (RR)
In a Spine-and-Leaf, we don't want every Leaf to talk to every other Leaf (Full Mesh). We use the **Spine as a Route Reflector**. Every Leaf talks only to the Spine, and the Spine reflects those routes to all other Leaves.

---

## 🛠️ Global Maintenance

Each subdirectory has a `Makefile`. To prepare your entire environment:
```bash
# Build all parts
for d in P1 P2 P3; do (cd $d && make); done

# Clean all parts
for d in P1 P2 P3; do (cd $d && make fclean); done
```

*Made with 💻 by **mbekheir** for the 42 Network BADASS Project.*
