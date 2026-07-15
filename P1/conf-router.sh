# -------------------------------------------------------------------------
# FRR Daemons configuration for Router _wil-2
# Language: English Comments
# -------------------------------------------------------------------------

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