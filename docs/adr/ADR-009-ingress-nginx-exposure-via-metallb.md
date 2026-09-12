[← Back to ADR index](README.md)

# ADR-009 Expose ingress-nginx via MetalLB, Not NodePort

## Context

k3s's bundled ServiceLB was disabled at install time, so `type:
LoadBalancer` Services have no fulfiller on this cluster until something
else provides one. ingress-nginx needs *some* way to actually receive
external traffic on the QA cluster's single worker node - the two
realistic options were a `NodePort` Service (no new component) or
installing MetalLB to hand out a real `LoadBalancer` IP.

## Decision

- Install MetalLB as its own ArgoCD Application
  (`infrastructure/argocd/applications/platform/metallb.yaml`).
- Configure it with a Layer 2 `IPAddressPool` - a small range of
  otherwise-unused addresses on the lab's LAN, reserved for MetalLB to
  hand out.
- Point ingress-nginx's controller Service (`type: LoadBalancer`) at that
  pool, so it gets a stable IP.

## Alternatives Considered

- **NodePort.** Nothing new to install. Rejected: every future
  `LoadBalancer`-type Service (Kafka, Redis, OpenSearch, if any end up
  needing external exposure) would still need MetalLB installed eventually
  anyway - doing it now avoids a second migration of the ingress-nginx
  Service config, plus a temporary `.local` hosts entry pointing at a node
  IP and a non-standard port.

## Consequences

Positive:
- ingress-nginx (and any future `LoadBalancer` Service) gets a stable IP
  reachable on standard ports, matching how ingress works on a real cloud
  cluster - closer to production behavior than a NodePort would be.
- One less thing to migrate later when Kafka/Redis/OpenSearch are added,
  if any of them end up needing `LoadBalancer` exposure.

Negative:
- One more component to run on an already resource-constrained worker
  node, and one more thing that can be misconfigured (a wrong or
  colliding IP range). The chosen range is only checked against this
  project's own reservations, not every other device on the LAN - worth
  re-checking if MetalLB ever silently fails to hand out an IP.
- Only Layer 2 mode is used (no BGP, Border Gateway Protocol) - fine for
  this single-subnet lab, but only a slice of what MetalLB can actually
  do in a bigger, multi-router setup.

## Status

Accepted
