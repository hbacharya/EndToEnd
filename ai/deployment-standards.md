# Deployment & Infrastructure Standards

## Scope
<!-- Learning project: two environments only. LIVE is a temporary trial, not kept running continuously. -->

## Environments

QA:
- A k3s cluster running on Ubuntu VM(s) inside Hyper-V, on the developer's local laptop.
- Always available. Primary environment for daily development and automated verification.

LIVE:
- AWS EKS.
- Temporary/trial only — provisioned on demand, torn down after use. Never assume it is running.

## Tooling Boundaries
<!-- Each tool owns exactly one responsibility, so two tools never manage the same resource. -->

- Terraform provisions compute only, nothing above it.
  - QA: creates Ubuntu VM(s) on local Hyper-V via the Hyper-V provider.
  - LIVE: creates the EKS cluster, VPC, node groups, and IAM via the AWS provider.
- Ansible configures the QA VM(s) only, after Terraform creates them: installs k3s (multi-node), joins nodes into a cluster, and bootstraps ArgoCD onto it. Not used for LIVE — EKS manages its own nodes, and ArgoCD there is bootstrapped by Terraform instead.
- ArgoCD owns every workload deployment after bootstrap, on both environments: the three apps, Kafka, Redis, OpenSearch, cert-manager, ingress. GitOps-managed. Terraform and Ansible never touch workloads once ArgoCD is installed — they only ever install ArgoCD itself.
- Helm packages public/vendor workloads only (ArgoCD itself, cert-manager, ingress-nginx, MetalLB, Kafka/Redis/OpenSearch). Kustomize packages this project's own application workloads (the three `todo-*` apps) — a base plus per-environment overlays under `kustomize/` in the `todo-gitops` repository. Each resource is owned by exactly one of the two tools, never both.

## Build Once, Deploy Many

- Each app's container image is built exactly once in CI and reused unchanged across QA and LIVE.
- Only configuration (Kustomize overlays or Helm values: config, replica counts, ingress hosts) differs per environment — never the image.

## TLS

- No real domain is owned. Use cert-manager with a self-signed ClusterIssuer in both QA and LIVE to enable HTTPS with development certificates.
- Do not use Let's Encrypt/ACME — it requires a real, publicly resolvable domain.

## CI/CD Flow

- Single trunk branch, `main`. See
  `docs/adr/ADR-001-repository-and-branching-strategy.md` for the full rationale.
- Feature branches merge into `main` via PR. CI (build + unit tests) runs on the
  feature branch PR and again on `main` after merge, only for changes that affect the
  apps or the pipeline; documentation and infrastructure changes build nothing.
- The `main` merge is also the only place the container image is built: build, test,
  build the image, push it, tagged with the commit SHA/build id.
- Promotion to QA and LIVE is deployment *state* (which tag is currently deployed per
  environment), tracked outside this repo in the `todo-gitops` repository, not as a
  branch merge here. CI promotes QA after each `main` build; LIVE promotion is not built
  yet and stays manual. See `docs/adr/ADR-002-deployment-promotion-via-gitops-repo.md`.
- LIVE deployment additionally includes provisioning the EKS cluster first if it isn't
  already running (LIVE is temporary/on-demand), and is gated by an explicit manual
  approval step. LIVE never triggers its own image build.
- Keep images on GitHub Container Registry (ghcr.io).

## Folder Map

- `infrastructure/terraform/environments/{qa,live}` — environment-specific Terraform root modules.
- `infrastructure/terraform/modules` — reusable modules (Hyper-V VM, EKS cluster).
- `infrastructure/ansible` — playbooks/roles for QA VM configuration (k3s install, ArgoCD bootstrap).
- `infrastructure/helm/<name>` — one Helm chart per public/vendor workload, with `values-qa.yaml` / `values-live.yaml`.
- `infrastructure/argocd/{applications,projects}` — ArgoCD Application/Project manifests for the platform, plus the `todo-apps-*` Application that points at `todo-gitops`.
- `infrastructure/kubernetes` — raw manifests for cluster-level prerequisites not owned by an ArgoCD-managed Helm release or Kustomize overlay, if any arise.
- `todo-gitops` (separate repository) — `kustomize/todo-{api,ui,worker}` (base plus `overlays/{qa,live}`) and `argocd/{qa,live}` Application manifests. People edit the manifests; only CI writes image tags.
