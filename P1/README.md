# Part 1: GNS3 Configuration with Docker

This directory contains the source files, configurations, and build environments for **Part 1** of the BADASS project. Here, we build custom Docker images for both standard hosts and FRRouting (FRR) routers, and we configure them within GNS3 under strict constraints (no default IP addresses on startup).

---

## 📂 Part 1 Contents

* **`_mbekheir-host/`**: Docker context for the host image based on Alpine Linux.
* **`_mbekheir-router/`**: Docker context for the routing node based on the FRRouting package.
* **`Makefile`**: Automation script to build, clean, and manage the Docker images.
* **`P1.gns3project`**: The fully exported portable GNS3 project for Part 1.

---

## ⚙️ Docker Entrypoints & Startup Configurations

These configurations define how the virtual nodes boot up and prepare themselves in the GNS3 sandbox.

### 🖥️ Host Startup Configuration (`conf-host.md`)

When a host (e.g., `_wil-1_host` / `_mbekheir-host`) boots, it starts in a clean slate. Per the subject requirements, **no default IP addresses** are configured on startup. The manual configuration script is integrated here:

```bash
# Ensure the loopback interface is active
ip link set dev lo up

# Ethernet interface connected to the network
# Left unconfigured (no IP) as per subject requirements for Part 1
ip link set dev eth0 up
```

### 🛣️ Router Daemon Configuration (`conf-router.md`)

The router container uses **FRRouting** to run dynamic routing engines. On startup, the `zebra` core manager and the required daemons (`bgpd`, `ospfd`, `isisd`) are enabled in `/etc/frr/daemons`. Below is the integrated startup config for the routing engines:

```ini
# Enable the core routing manager daemon
zebra=yes

# Enable Border Gateway Protocol daemon (Required)
bgpd=yes

# Enable Open Shortest Path First daemon (Required)
ospfd=yes

# Enable Intermediate System to Intermediate System daemon (Required)
isisd=yes

# Optimization and logging arguments for the supervisor
frr_options="--daemon -A 127.0.0.1"
zebra_options="  -A 127.0.0.1 -s 90000000"
bgpd_options="   -A 127.0.0.1"
ospfd_options="  -A 127.0.0.1"
isisd_options="  -A 127.0.0.1"
```

---

## 🛠️ Build and Setup Instructions

### 1. Build the Docker Images
From this directory, use the `Makefile` to build both images:
```bash
make
```
This will build:
* `p1-host-mbekheir` (Alpine Linux)
* `p1-router-mbekheir` (FRRouting with pre-configured daemons)

### 2. GNS3 Import Settings
In GNS3, go to **Preferences** -> **Docker containers** and import both images with these settings:

* **Host Node:**
  * **Image:** `p1-host-mbekheir:latest`
  * **Network Adapters:** `1`
  * **Start command:** `/bin/bash`
  * **Template Name:** `host_mbekheir`

* **Router Node:**
  * **Image:** `p1-router-mbekheir:latest`
  * **Network Adapters:** `3` (or more)
  * **Start command:** `/bin/bash -c "/usr/lib/frr/frrinit.sh start && exec /bin/bash"`
  * **Template Name:** `router_mbekheir`

---

## 🔬 Peer-Defense Validation Checklist

* [ ] **No Default IPs:** Confirm that when you start the machines, running `ip addr` show no IP addresses assigned to `eth0`.
* [ ] **FRRouting Status:** Access the router console and run `vtysh`. Check that `show running-config` is accessible.
* [ ] **Active Daemons:** From the router's bash console, run:
  ```bash
  ps aux | grep -E "zebra|bgpd|ospfd|isisd"
  ```
  Ensure all four daemons are actively running.
