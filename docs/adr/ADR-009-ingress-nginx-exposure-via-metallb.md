# ADR-009 Expose ingress-nginx via MetalLB, Not NodePort

## Context

k3s's bundled ServiceLB was disabled at install time
([ADR-005](ADR-005-k3s-traefik-servicelb-disabled.md)), so `type:
LoadBalancer` Services have no fulfiller on this cluster until something
else provides one. ingress-nginx (this session's other new
ArgoCD-managed workload) needs *some* way to actually receive external
traffic on the QA cluster's single worker node - the two realistic options
were a `NodePort` Service (no new component) or installing MetalLB to hand
out a real `LoadBalancer` IP.

## Decision

Install MetalLB as its own ArgoCD Application
(`infrastructure/argocd/applications/platform/metallb.yaml`), configured
with a Layer 2 `IPAddressPool` of `192.168.1.210-192.168.1.220` (from the
local chart at `infrastructure/helm/metallb-config` - see that chart's
`values-qa.yaml` for why this range was chosen). ingress-nginx's
controller Service is `type: LoadBalancer`, and gets a stable IP from that
pool.

## Alternatives Considered

- **NodePort.** Nothing new to install, and ADR-005 explicitly anticipated
  it as a "nearer-term stopgap." Rejected for this session specifically
  because `docs/roadmap/backlog.md`'s "Immediately next" line already
  grouped MetalLB with ingress-nginx and cert-manager as one package, and
  every future `LoadBalancer`-type Service (Kafka, Redis, OpenSearch, if
  any end up needing external exposure) would otherwise still need MetalLB
  installed later anyway - doing it now avoids a second migration of the
  ingress-nginx Service config, and a temporary `.local` hosts entry
  pointing at a node IP plus a non-standard port.

## Consequences

Positive:
- ingress-nginx (and any future `LoadBalancer` Service) gets a stable,
  standard-port-reachable IP, matching how ingress works on a real cloud
  cluster - closer to production behavior than a NodePort would be.
- One less thing to migrate later when Kafka/Redis/OpenSearch are added,
  if any of them end up needing `LoadBalancer` exposure.

Negative:
- One more component to run and understand on a resource-constrained
  single-worker VM, and one more thing that can misconfigure (a wrong or
  colliding address pool). The `192.168.1.210-220` range is only verified
  against *this project's own* reservations (DHCP pool, VM static IPs) -
  not against every other device on the LAN, since Terraform/Ansible have
  no visibility into devices they didn't provision. Confirmed correct at
  time of writing; worth re-checking if it ever silently fails to get an
  external IP.
- Layer 2 mode only (no BGP) - fine for this single-subnet lab, but a
  narrower slice of MetalLB's actual feature set than a multi-router
  production deployment would exercise.

## Status

Accepted
