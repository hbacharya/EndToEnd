# Workload Applications

Empty for now. This directory is where ArgoCD `Application` manifests for
Kafka, Redis, OpenSearch, and the three `todo-*` apps will go once each is
actually ready to deploy - see
[`docs/roadmap/backlog.md`](../../../../docs/roadmap/backlog.md).

Split out from `../platform/` (cert-manager, ingress-nginx, MetalLB) so
platform infrastructure and application workloads stay visually and
organizationally separate as the workload count grows - see
[`docs/adr/ADR-010-argocd-app-of-apps-structure.md`](../../../../docs/adr/ADR-010-argocd-app-of-apps-structure.md).

The root `Application` at `infrastructure/argocd/root-app.yaml` recurses
into both this directory and `../platform/`, so a new file dropped in here
is picked up automatically on the next sync - no change to the root
Application itself is needed.
