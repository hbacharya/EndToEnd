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
- Helm is the only packaging format for workloads (apps and third-party services alike). No Kustomize — do not add kustomize manifests; `infrastructure/kustomize/` is unused for now. We can consider it for later use (thinking to use Helm for public images while Kustomize for application's images). 

## Build Once, Deploy Many

- Each app's container image is built exactly once in CI and reused unchanged across QA and LIVE.
- Only Helm values (config, replica counts, ingress hosts) differ per environment — never the image.

## TLS

- No real domain is owned. Use cert-manager with a self-signed ClusterIssuer in both QA and LIVE to enable HTTPS with development certificates.
- Do not use Let's Encrypt/ACME — it requires a real, publicly resolvable domain.

## CI/CD Flow

- Feature branches merge into `develop` via PR.
- A merge to `develop` triggers CI: build, test, build the container image, push it, then auto-deploy to QA by bumping the image tag in QA's Helm values (ArgoCD auto-syncs from there).
- LIVE deployment is manual and separate from the QA pipeline: triggered on demand, gated by an explicit approval step, and includes provisioning the EKS cluster first if it isn't already running. It deploys the exact image already verified in QA — LIVE never triggers its own image build.
- Keep images on github images

## Folder Map

- `infrastructure/terraform/environments/{qa,live}` — environment-specific Terraform root modules.
- `infrastructure/terraform/modules` — reusable modules (Hyper-V VM, EKS cluster).
- `infrastructure/ansible` — playbooks/roles for QA VM configuration (k3s install, ArgoCD bootstrap).
- `infrastructure/helm/todo-{api,ui,worker}` — one Helm chart per app, with `values-qa.yaml` / `values-live.yaml`.
- `infrastructure/argocd/{applications,projects}` — ArgoCD Application/Project manifests.
- `infrastructure/kubernetes` — raw manifests for cluster-level prerequisites not owned by an ArgoCD-managed Helm release, if any arise.
