# Workload Applications

ArgoCD `Application` manifests for workloads, as opposed to platform
infrastructure in `../platform/`.

- `todo-apps-qa.yaml` points at the `todo-gitops` repository, which holds one
  `Application` and the Kustomize manifests per `todo-*` app - see
  [`ADR-002`](../../../../docs/adr/ADR-002-deployment-promotion-via-gitops-repo.md).
- Kafka, Redis and OpenSearch will each get an `Application` here once they are
  ready to deploy - see
  [`docs/roadmap/backlog.md`](../../../../docs/roadmap/backlog.md).

The root `Application` at `infrastructure/argocd/root-app.yaml` recurses
into both this directory and `../platform/`, so a new file dropped in here
is picked up automatically on the next sync - no change to the root
Application itself is needed. See
[`ADR-010`](../../../../docs/adr/ADR-010-argocd-app-of-apps-structure.md).
