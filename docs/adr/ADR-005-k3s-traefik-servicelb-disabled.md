# ADR-005 Disable k3s's Bundled Traefik and ServiceLB

## Context

k3s ([ADR-004](ADR-004-qa-kubernetes-distribution-k3s.md)) bundles and auto-enables two components by default: the
**Traefik** ingress controller, and **ServiceLB** - a lightweight built-in
fulfiller for `type: LoadBalancer` Services on bare-metal/VMs, where no
cloud provider exists to provision one. This project's plan
([`ai/deployment-standards.md`](../../ai/deployment-standards.md); confirmed session 003) is ArgoCD-managed
**ingress-nginx** as the ingress controller, and **MetalLB** (a
deliberately deferred future learning topic) instead of relying on
ServiceLB. Running k3s's bundled defaults alongside their intended
replacements would have both pairs fighting over the same ports/Service
type.

This is QA-specific: LIVE (AWS EKS) never runs k3s at all (see
[`ai/deployment-standards.md`](../../ai/deployment-standards.md#tooling-boundaries)'s
"Tooling Boundaries" section), so Traefik/ServiceLB never exist there in
the first place - nothing to disable.

## Decision

Disable both at k3s install time, via `INSTALL_K3S_EXEC="server --disable
traefik --disable servicelb"`
(`infrastructure/ansible/roles/k3s_server/tasks/main.yml`).

## Alternatives Considered

- **Leave Traefik/ServiceLB enabled and use them as the actual ingress/LB
  mechanism**, dropping the ingress-nginx/MetalLB plan. Rejected:
  ingress-nginx was already the working assumption for this project's
  ArgoCD-managed workload list going into this session, and no compelling
  reason surfaced to switch away from it; ServiceLB also has none of the
  advanced IP-pool/announcement features MetalLB offers if ever needed.
- **Leave them enabled temporarily, disable later** once ingress-nginx and
  MetalLB are actually installed. Rejected: this would require an active
  migration step later (uninstalling Traefik/ServiceLB, with a real risk of
  port 80/443 conflicts mid-migration), versus zero cost to disable now,
  before anything depends on them.

## Consequences

Positive:
- No port conflicts when ingress-nginx and MetalLB are installed later via
  ArgoCD.
- The gap is visible rather than silently masked: no ingress route and no
  `LoadBalancer` external IPs exist until the real replacements are
  deployed, instead of quietly running on defaults nobody chose.

Negative:
- No ingress route exists yet for anything on the cluster, including
  ArgoCD's own UI - initial access is via `kubectl port-forward` (or a
  NodePort as a nearer-term stopgap) until ingress-nginx is deployed.
- Any `type: LoadBalancer` Service stays `<pending>` with no external IP
  until MetalLB is installed - a known, deliberate gap, not a bug, but
  worth remembering if it's forgotten later.

## Status

Accepted
