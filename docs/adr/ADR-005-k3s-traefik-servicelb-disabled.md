[← Back to ADR index](README.md)

# ADR-005 Disable k3s's Bundled Traefik and ServiceLB

## Context

k3s automatically enables two bundled components: the **Traefik** ingress
controller, and **ServiceLB**, a simple built-in way to give
`type: LoadBalancer` Services an external IP on bare-metal/VMs. This
project's plan is to use ArgoCD-managed **ingress-nginx** for ingress and
**MetalLB** for load balancing instead. Running the bundled defaults
alongside their replacements would have both pairs fighting over the same
ports and Service type.

This only affects QA - LIVE runs on AWS EKS, which never runs k3s, so
Traefik/ServiceLB don't exist there to begin with.

## Decision

Disable both at k3s install time, via `INSTALL_K3S_EXEC="server --disable
traefik --disable servicelb"`
(`infrastructure/ansible/roles/k3s_server/tasks/main.yml`).

## Alternatives Considered

- **Keep Traefik/ServiceLB enabled and use them instead of
  ingress-nginx/MetalLB.** Rejected: ingress-nginx was already the plan,
  and no good reason came up to switch. ServiceLB also lacks the
  advanced IP-pool/announcement features MetalLB offers if ever needed.
- **Leave them enabled for now, disable later** once ingress-nginx and
  MetalLB are actually installed. Rejected: that means an extra migration
  step later (uninstalling Traefik/ServiceLB, risking port 80/443
  conflicts), versus turning them off now for free.

## Consequences

Positive:
- No port conflicts when ingress-nginx and MetalLB are installed later.
- The gap is easy to see: no ingress route and no `LoadBalancer` external
  IPs exist until the real replacements are deployed, instead of quietly
  running on defaults nobody chose.

Negative:
- No ingress route exists yet for anything on the cluster, including
  ArgoCD's own UI - access it via `kubectl port-forward` (or a NodePort as
  a stopgap) until ingress-nginx is deployed.
- Any `type: LoadBalancer` Service stays stuck at `<pending>` with no
  external IP until MetalLB is installed. This is expected, not a bug -
  but easy to forget later.

## Status

Accepted
