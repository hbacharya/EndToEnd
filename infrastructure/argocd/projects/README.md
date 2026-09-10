# AppProjects

Empty for now, deliberately - every Application in this repo currently
uses ArgoCD's built-in `default` AppProject rather than a custom one. See
[`docs/adr/ADR-010-argocd-app-of-apps-structure.md`](../../../docs/adr/ADR-010-argocd-app-of-apps-structure.md)
("custom AppProjects deferred") for why, and
[`docs/roadmap/backlog.md`](../../../docs/roadmap/backlog.md) for when to
revisit it (once platform and application workloads need genuinely
different RBAC/destination restrictions, not just organizational
separation - which `applications/platform/` vs `applications/workloads/`
already provides on its own).
