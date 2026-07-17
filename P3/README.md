# Part 3: Discovering BGP with EVPN

This directory contains the source files, configurations, and build environments for **Part 3** of the BADASS project. This final part focuses on implementing a modern Data Center architecture using **BGP-EVPN** (Ethernet VPN) as the control plane for our **VXLAN** overlay.

We deploy a **Spine-and-Leaf** topology (also known as a Clos network) utilizing a **Route Reflector (RR)** to scale the IBGP peerings and enable dynamic MAC address discovery across the fabric.

---

## 📂 Part 3 Contents

* **`_mbekheir-host/`**: Docker context for Alpine host nodes (includes automated configuration for L2 connectivity).
* **`_mbekheir-router/`**: Docker context for FRR VTEP/RR nodes (includes multi-role automated startup scripts).
* **`Makefile`**: Automation script to build and manage Part 3 images.
* **`P3.gns3project`**: The fully exported portable GNS3 project for Part 3.

---

## ⚙️ Docker Entrypoints & Role-Based Scripting

Part 3 uses a highly automated approach where a single Router image can take on multiple roles (**Spine** or **Leaf**) based on Environment Variables.

### 🖥️ Host Configuration (`_mbekheir-host/scripts/configure_host.sh`)

The host initialization script is straightforward. It sets up the IP and reduces the MTU to **1400** to account for the VXLAN encapsulation overhead (avoiding fragmentation).

**Required Environment Variable:** `HOST_IP` (e.g., `20.1.1.1/24`)

```bash
# Assign the host IP
ip addr add "$HOST_IP" dev eth0
# Optimize MTU for VXLAN (1500 - 50 bytes overhead = 1450, 1400 is safer)
ip link set dev eth0 mtu 1400
ip link set dev eth0 up
```

---

### 🛣️ Router Multi-Role Setup (`_mbekheir-router/scripts/configure_router.sh`)

The router image dynamically bootstraps based on the `ROUTER_ROLE` variable. It handles the Underlay (OSPF peering) and the Overlay (VXLAN/Bridge) automatically.

#### **Core Bootstrap (All Roles):**
```bash
# Configure Loopback (used as BGP Router-ID and VTEP Source)
ip addr add "$LOOPBACK_IP" dev lo
# Assign loopback IP to eth0 for OSPF Unnumbered / Peering identity
ip addr add "$LOOPBACK_IP" dev eth0
# Bring up physical transit interfaces
ip link set eth0 up
ip link set eth1 up
ip link set eth2 up
```

#### **Role: Spine (Route Reflector)**
The Spine acts as the hub for all BGP sessions. It doesn't participate in the L2 bridge but reflects routes between Leaf nodes.
**Variables:** `ROUTER_ROLE=spine`, `LOOPBACK_IP=1.1.1.1/32`

```bash
# Inject core transit routes to Leaf 1, 2, and 3
ip route add 1.1.1.2/32 dev eth0
ip route add 1.1.1.3/32 dev eth1
ip route add 1.1.1.4/32 dev eth2
```

#### **Role: Leaf (VTEP)**
The Leaf nodes are where the VXLAN tunnels originate and terminate. They bridge local host traffic into the EVPN fabric.
**Variables:** `ROUTER_ROLE=leaf`, `LOOPBACK_IP=1.1.1.x/32`, `VNI=10`

```bash
# 1. Create software bridge
ip link add br0 type bridge
ip link set br0 up
ip link set eth1 master br0

# 2. Create VXLAN interface (Mapping to Loopback IP)
ip link add vxlan10 type vxlan id 10 local "$LOOPBACK_RAW" dstport 4789
ip link set dev vxlan10 up
ip link set vxlan10 master br0

# 3. Static route to reach the Spine
ip route add 1.1.1.1/32 dev eth0
```

---

## 🛠️ Build and Setup Instructions

### 1. Build the Docker Images
```bash
cd P3
make
```

### 2. GNS3 Node Configuration
For each node, set the following **Environment Variables** in GNS3:

* **Spine (R1):**
  - `ROUTER_ROLE=spine`
  - `LOOPBACK_IP=1.1.1.1/32`
* **Leaf 1 (R2):**
  - `ROUTER_ROLE=leaf`
  - `LOOPBACK_IP=1.1.1.2/32`
* **Host 1:**
  - `HOST_IP=20.1.1.1/24`

---

## 🔬 Peer-Defense Validation Checklist

* [ ] **Underlay Check:** Ensure all routers see each other via OSPF:
  ```bash
  vtysh -c "show ip ospf neighbor"
  ```
* [ ] **BGP EVPN Check:** Verify the Spine (RR) has established sessions with all Leaves:
  ```bash
  vtysh -c "show bgp l2vpn evpn summary"
  ```
* [ ] **Type 3 Discovery:** Stop all hosts. Check that only Type 3 routes exist (IMET):
  ```bash
  vtysh -c "show bgp l2vpn evpn route"
  ```
* [ ] **Type 2 Discovery:** Start one host. Verify that a **Type 2 route** (MAC Advertisement) is automatically generated and visible on other Leaf nodes without manual configuration.
* [ ] **Connectivity:** Perform a ping between hosts. Inspect traffic on the Spine-Leaf link to see the **VXLAN + EVPN** control plane in action.
