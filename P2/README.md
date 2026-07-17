# Part 2: Discovering a VXLAN

This directory contains the source files, configurations, and build environments for **Part 2** of the BADASS project. In this part, we build and deploy virtual bridges (`br0`) and **VXLAN** tunnels (using **VNI 10**) across two distinct nodes.

We explore two methods of VXLAN tunnel configuration:
1. **Static Unicast Mode:** Tunnels are mapped point-to-point between exact peer IP addresses.
2. **Dynamic Multicast Mode:** Tunnels are mapped to a multicast IP group (`239.1.1.1`) to automatically flood BUM (Broadcast, Unknown Unicast, Multicast) traffic.

---

## 📂 Part 2 Contents

* **`_mbekheir-host/`**: Docker context for Alpine host nodes.
* **`_mbekheir-router/`**: Docker context for FRR VTEP nodes (includes automated routing startup scripts).
* **`Makefile`**: Automation script to build and manage Part 2 images.
* **`P2.gns3project`**: The fully exported portable GNS3 project for Part 2.

---

## ⚙️ Docker Entrypoints & Automated Scripting

In Part 2, configuration is fully automated via GNS3 custom Node Settings using environment variables. When a router node boots, its `ENTRYPOINT` script `/usr/local/bin/configure_router.sh` executes the network bootstrapping dynamically.

Let's look at how the legacy static shell scripts translate to this modern automated entrypoint:

### 🖥️ Host Client Network Setup (`conf-host.md`)

Each host (e.g., `_mbekheir-host-1` and `_mbekheir-host-2`) is brought up and assigned an IP address inside the virtual Layer 2 segment (VNI 10):

#### **Host 1 Setup:**
```bash
# Ensure the loopback interface is active
ip link set dev lo up

# Assign an IP address inside the virtual Layer 2 domain (VNI 10)
ip addr add 20.1.1.1/24 dev eth0
ip link set dev eth0 up
```

#### **Host 2 Setup:**
```bash
# Ensure the loopback interface is active
ip link set dev lo up

# Assign an IP address in the SAME subnet as host 1
ip addr add 20.1.1.2/24 dev eth0
ip link set dev eth0 up
```

---

### 🛣️ Router VTEP Network Setup (`conf-router.md`)

Below are the underlying manual configuration steps for both routers to create the software bridge and link the VXLAN tunnel interface.

#### **Router 1 manual steps:**
```bash
# 1. Configure the physical Underlay interface facing the peer router
ip addr add 10.1.1.1/30 dev eth0
ip link set dev eth0 up

# 2. Create the software bridge (acts as our local virtual switch)
ip link add name br0 type bridge
ip link set dev br0 up

# 3. Join the local host interface (eth1) to the bridge
ip link set eth1 master br0
ip link set dev eth1 up

# 4. Create the VXLAN interface (VNI 10, Port 4789)
# Static Option:
# ip link add vxlan10 type vxlan id 10 dev eth0 local 10.1.1.1 remote 10.1.1.2 dstport 4789

# Multicast Option (Used for dynamic flood and learn):
ip link add vxlan10 type vxlan id 10 dev eth0 local 10.1.1.1 group 239.1.1.1 dstport 4789

ip link set dev vxlan10 up

# 5. Join the VXLAN tunnel interface to the bridge
ip link set vxlan10 master br0
```

#### **Router 2 manual steps:**
```bash
# 1. Configure the physical Underlay interface
ip addr add 10.1.1.2/30 dev eth0
ip link set dev eth0 up

# 2. Create the software bridge
ip link add name br0 type bridge
ip link set dev br0 up

# 3. Join the local host interface (eth1) to the bridge
ip link set eth1 master br0
ip link set dev eth1 up

# 4. Create the VXLAN interface
# Static Option:
# ip link add vxlan10 type vxlan id 10 dev eth0 local 10.1.1.2 remote 10.1.1.1 dstport 4789

# Multicast Option:
ip link add vxlan10 type vxlan id 10 dev eth0 local 10.1.1.2 group 239.1.1.1 dstport 4789

ip link set dev vxlan10 up

# 5. Join the VXLAN tunnel interface to the bridge
ip link set vxlan10 master br0
```

---

### ⚡ Automatic GNS3 Scripting (`_mbekheir-router/scripts/configure_router.sh`)

In the GNS3 project, you don't need to type the manual commands above. The Docker image uses an entrypoint script that reads environment variables directly from **GNS3 Node Settings**.

To configure the node, right-click on the Router node in GNS3, select **Configuration**, and add the following variables under **Environment**:

* **Router 1 Settings:**
  ```text
  LOCAL_IP=10.1.1.1/30
  GROUP=239.1.1.1
  VNI=10
  ```
* **Router 2 Settings:**
  ```text
  LOCAL_IP=10.1.1.2/30
  GROUP=239.1.1.1
  VNI=10
  ```

If you wish to switch to **Static Mode**, clear the `GROUP` variable and specify `REMOTE_IP` instead:
* Router 1: `LOCAL_IP=10.1.1.1/30`, `REMOTE_IP=10.1.1.2`
* Router 2: `LOCAL_IP=10.1.1.2/30`, `REMOTE_IP=10.1.1.1`

---

## 🛠️ Build and Setup Instructions

### 1. Build the Docker Images
```bash
cd P2
make
```

### 2. GNS3 Import Settings
* **Host Node Template:**
  * **Image:** `p2-host-mbekheir:latest`
  * **Network Adapters:** `1`
  * **Start command:** `/bin/bash`
* **Router Node Template:**
  * **Image:** `p2-router-mbekheir:latest`
  * **Network Adapters:** `3` (or more)
  * **Start command:** `/usr/local/bin/configure_router.sh`

---

## 🔬 Peer-Defense Validation Checklist

* [ ] **Ping Check:** Host 1 (`20.1.1.1`) can successfully ping Host 2 (`20.1.1.2`).
* [ ] **Multicast Group Verification:** From Router console, check the VXLAN details:
  ```bash
  ip -d link show vxlan10
  ```
  Ensure `group 239.1.1.1` and `id 10` are printed.
* [ ] **Bridge Port Verification:** Ensure both interfaces are correctly bridged:
  ```bash
  brctl show br0
  ```
  Both `eth1` and `vxlan10` should be listed as ports under `br0`.
* [ ] **Wireshark Capture:** Packet inspection shows outer IP packets on `eth0` encapsulated in UDP port 4789 with VXLAN Network Identifier (VNI) = 10.
