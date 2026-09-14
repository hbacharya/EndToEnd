[← Back to learning index](../README.md)

# MetalLB concepts

MetalLB is a load-balancer implementation for bare-metal Kubernetes
clusters - it does the job a cloud provider's own controller does for a
`type: LoadBalancer` Service, for clusters that don't run on a cloud.

---

## What is it?

A controller plus a set of agents that hand out and announce real
external IP addresses for `LoadBalancer` Services.

- On AWS/GCP/Azure, a cloud controller provisions a real external IP
  automatically the moment a `LoadBalancer` Service is created. Bare
  metal/VMs have no such thing built in - MetalLB fills that specific
  gap.

## Why do we need it?

Without something providing that IP, a `type: LoadBalancer` Service just
sits at `<pending>` forever - no external IP ever gets assigned.

- k3s ships its own lightweight built-in fulfiller for this (ServiceLB),
  but MetalLB is the more full-featured, commonly used alternative once
  ServiceLB's simplicity becomes limiting.

## What it does

Watches for `LoadBalancer` Services, assigns each one a free IP from a
configured pool, and makes the local network actually route to it.

- The address pool is configured separately, via MetalLB's own
  `IPAddressPool` custom resource - MetalLB only ever hands out
  addresses from that pool, never anything outside it.
- **Announcing** that IP onto the network happens one of two ways:
  - **Layer 2 mode** - one node answers ARP/NDP for the IP, as if it
    owned it directly. Simple, no special network hardware/config
    needed, but all traffic for that IP funnels through whichever one
    node is currently announcing it.
  - **BGP mode** - MetalLB peers with real routers using the BGP routing
    protocol, advertising the IP properly across multiple nodes at
    once. More scalable, but needs BGP-capable network hardware to peer
    with.

## Simple example

Say you want any `type: LoadBalancer` Service in the cluster to actually
get a real IP, from the range `192.168.1.210-192.168.1.220`.

1. You create an `IPAddressPool` naming that range - the pool MetalLB is
   allowed to hand out addresses from.
2. You create an `L2Advertisement` referencing that pool - telling
   MetalLB to announce those addresses over Layer 2 (ARP/NDP).
3. From then on, MetalLB notices any `LoadBalancer` Service with no IP
   yet, assigns it the next free address from that pool, and announces
   it on the network automatically - no more `<pending>`.
