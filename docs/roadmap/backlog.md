[← Back to roadmap index](README.md)

# Consolidated Backlog

One merged, de-duplicated backlog pulled from [`intitial-prompt.md`](intitial-prompt.md),
[`from-claude.md`](from-claude.md), [`from-copilot.md`](from-copilot.md), [`from-gemini.md`](from-gemini.md), [`devops-setup-ideas.md`](devops-setup-ideas.md),
and [`status.md`](status.md) - those files are left as-is (historical record of how the
plan evolved across different AI harnesses); **this file is the one to work
from going forward.**

Status legend: `[ ]` not started · `[/]` in progress · `[x]` done

---

## Repository & process foundation
- [x] Repository structure, [`AGENTS.md`](../../AGENTS.md), `ai/*.md` standards docs
- [x] ADR structure and process ([`docs/adr/`](../adr/))
- [x] Branch strategy defined - [`ADR-001`](../adr/ADR-001-repository-and-branching-strategy.md)
      (single trunk, `main`). ADR-001 originally named the trunk `develop`,
      never actually created in the repo (only `main` ever existed) - a
      naming slip, not a real decision (the decision that mattered was
      "single trunk", not its label), so corrected in place this session
      rather than superseded via a new ADR.
- [ ] Versioning strategy defined

## AI & agentic development
- [ ] GitHub Copilot harness with repo-level instructions
- [x] Claude Code integrated for agentic workflows
- [ ] Compare Copilot vs. Claude Code workflows

## Frontend (Vue 3)
- [x] Vue 3 + TypeScript app scaffolded, connected to API, CORS configured
- [ ] Pinia state management
- [ ] Routing structure
- [ ] Basic CSS/styling pass, accessibility pass
- [ ] Component tests (Vitest / Vue Test Utils)
- [ ] Multi-stage Dockerfile (Nginx runtime)

## Backend (ASP.NET Core API)
- [x] Clean Architecture layering (Domain / Application / Infrastructure / API)
- [ ] CQRS via MediatR
- [ ] FluentValidation configured
- [ ] Structured logging
- [ ] API versioning
- [ ] OpenAPI/Swagger docs
- [ ] Multi-stage Dockerfile (non-root, chiseled base image)

## Data layer
- [ ] EF Core + SQLite
- [ ] Initial migration, seed data
- [ ] Repository / unit-of-work strategy (if warranted)
- [ ] Migration path to PostgreSQL/SQL Server for cluster deployments

## Authentication & authorization
- [ ] Evaluate Keycloak (or similar) for OAuth2/OIDC
- [ ] JWT bearer validation on API endpoints
- [ ] Role-based authorization

## Background processing & messaging
- [ ] Evaluate Hangfire vs. TickerQ, stand up a worker service
- [ ] Kafka in Kubernetes (Strimzi/KRaft)
- [ ] Kafka producer (API) + consumer (worker)
- [ ] A real event use case (e.g. `TodoCreated`/`TodoCompleted`)

## Caching
- [ ] Redis in Kubernetes
- [ ] Cache-aside/write-through strategy for hot endpoints
- [ ] Cache invalidation

## Testing
- [ ] xUnit unit tests (domain/application logic), TDD workflow
- [ ] Integration tests (`WebApplicationFactory`, Testcontainers)
- [ ] Frontend component tests
- [ ] Playwright end-to-end UI tests

## API quality & documentation
- [ ] OpenAPI/Swagger with example requests/responses
- [ ] Standard error handling (`ProblemDetails`)
- [ ] Health endpoints

## Containerization
- [ ] Dockerize API, UI, worker (multi-stage, non-root)
- [ ] Docker Compose for local dev

## QA infrastructure (Hyper-V / Terraform / k3s)
- [x] Terraform provisioning for QA VMs (`infrastructure/terraform/environments/qa`) -
      control-plane + worker, golden image pipeline, cloud-init - **done this
      session**
- [x] Ansible: k3s install on both nodes - control-plane + worker joined,
      Traefik and ServiceLB disabled at install (ingress-nginx and MetalLB
      planned separately) - **done this session**
- [x] Ansible: ArgoCD bootstrap - installed via Helm (`argo/argo-cd` chart,
      QA-trimmed resource values, Dex/notifications disabled), all pods
      healthy - **done this session**
- [x] Ingress controller for local routing - ingress-nginx, exposed via
      MetalLB (`LoadBalancer`), all as ArgoCD Applications - **done this
      session**
- [x] MetalLB for `LoadBalancer`-type Service IPs (QA) - **done this
      session**
- [ ] Kustomize for this project's own app deployment (todo-api/ui/worker) -
      base + per-environment overlays under `infrastructure/kustomize/`;
      Helm stays for public/vendor charts (ArgoCD itself, cert-manager,
      ingress-nginx, MetalLB, and Kafka/Redis/OpenSearch later). Decision
      made (see `ai/deployment-standards.md`'s Tooling Boundaries).

## Kubernetes platform (general)
- [ ] Namespaces, resource limits/requests
- [ ] API Gateway routing strategy (e.g. Ocelot, since it's built for
      ASP.NET Core) - routing, auth, rate limiting, request aggregation
      for external clients hitting our APIs
- [x] cert-manager for TLS (self-signed `ClusterIssuer` per deployment
      standards) - **done this session, QA**
- [ ] Service mesh (Linkerd / Istio / Envoy) - try mesh features (mTLS,
      traffic shaping, mesh-level observability). Also try the way to
      handle re-routing an in-flight request that fails mid-processing
      (e.g. its Pod crashes) - something a plain Kubernetes
      Service/LoadBalancer cannot do on its own.

## GitOps (ArgoCD)
- [x] Install ArgoCD (QA) - **done session 003**; LIVE still pending
      (EKS is temporary/on-demand - see `ai/deployment-standards.md`'s
      "Environments" section)
- [x] App-of-apps / application manifests (QA) - root `Application` +
      `platform`/`workloads` split - **done this session**; `workloads/`
      still empty until Kafka/Redis/OpenSearch/the apps are ready
- [ ] Auto-deploy to QA on CI completion
- [ ] Gated manual approval for LIVE promotion

## CI/CD
- [ ] GitHub Actions: build once, deploy many
- [ ] Lint, SAST, unit/integration tests, Playwright in CI before publish
- [ ] Immutable, semver-tagged images to GHCR
- [ ] Blue/Green or Canary strategy (Argo Rollouts)
- [ ] Rollback strategy
- [ ] (Optional) Evaluate a local CI tool (TeamCity) if actually needed

## Security & DevSecOps
- [ ] SAST (SonarQube or Snyk) in CI
- [ ] Dependency scanning (Dependabot or similar)
- [ ] Container image vulnerability scanning (e.g. Trivy)
- [ ] Basic OWASP checks as part of the build
- [ ] Secrets management (k8s Secrets -> Vault/AWS Secrets Manager later)
- [ ] Security headers, auth audit review

## Observability
- [ ] OpenTelemetry instrumentation (API + worker + frontend)
- [ ] OpenSearch for logs/traces
- [ ] Prometheus for metrics - pairs with Grafana dashboards below, and
      needed for HPA on custom/richer metrics beyond what metrics-server
      alone provides
- [ ] Grafana dashboards
- [ ] Distributed tracing, structured logs correlated with OTel trace IDs

## Distributed configuration & feature management
- [ ] Environment configuration strategy, ConfigMaps
- [ ] Feature flags (e.g. OpenFeature) for trunk-based rollout

## AWS / LIVE infrastructure
- [ ] Terraform: VPC/networking module
- [ ] Terraform: EKS module, IAM/IRSA
- [ ] Terraform remote state (S3 + DynamoDB locking)
- [ ] Evaluate Terraform Workspaces if LIVE ever needs multiple instances of
      itself (e.g. a staging vs. prod split purely within AWS) - not a fit
      for the QA vs. LIVE split itself, since their underlying
      infrastructure differs too much (Hyper-V vs. AWS) for one shared
      config to make sense (see `docs/learning/concepts/terraform.md`'s
      "Workspace" section).
- [ ] LIVE deployment pipeline (manual trigger, deploys QA-verified image only)

## Documentation & architecture
- [ ] Software design document
- [ ] C4 context/container diagrams, deployment/data-flow diagrams (Mermaid)
- [ ] Kafka event sequence diagrams

## Dependency & version currency (maintenance)
- [ ] **Periodically refresh the QA golden image against a current Ubuntu
      24.04 point release** - `golden-image.tf` caches the image indefinitely
      once built; delete `C:\HyperV\qa\golden\` and re-`apply` to rebuild
      against whatever Ubuntu publishes at that time, so nodes aren't running
      an increasingly-stale base image. See the "OS patching" discussion in
      [`docs/learning/`](../learning/) for the two patching models (in-place via Ansible vs.
      image-refresh) - this is the image-refresh half.
- [ ] **Standing principle: every tool/dependency in the stack gets updated
      on its own maintenance cycle, not just at initial setup** - Kafka,
      Redis, ArgoCD, k3s, .NET/Vue package versions, container base images,
      Terraform providers/CLI, `qemu-img`, etc. Whenever a component is
      actually added to the stack, treat "how/when do we pick up new
      versions of this" as part of adopting it, not an afterthought. Infra
      tooling specifically pinned today: `taliesins/hyperv`,
      `hashicorp/archive`/`local`/`null` provider versions in
      `environments/qa/versions.tf`, the Terraform CLI version, and
      `qemu-img` (pinned in `qemu_img_url`). Also now: `metallb` (0.16.1),
      `cert-manager` (1.21.1), and `ingress-nginx` (4.15.1) chart versions
      pinned via `targetRevision` in their ArgoCD `Application` manifests
      (`infrastructure/argocd/applications/platform/`) - **added this
      session**. The `argo/argo-cd` chart itself is still installed
      unpinned (`helm upgrade --install argocd argo/argo-cd`, no
      `--version`) - an existing gap from session 003, not introduced this
      session, but worth closing along with these for consistency.
- [ ] **Nice to have: mirror/vendor third-party Helm charts** (ArgoCD,
      cert-manager, ingress-nginx, MetalLB) into our own repo or an
      internal registry, instead of always referencing the upstream chart
      repo live. A pinned `targetRevision` only pins a version *string* -
      nothing stops an upstream repo from serving different content under
      that same version (mistake, or a compromised upstream), which
      `selfHeal` would then apply automatically with no review. Mirroring
      also removes the dependency on reaching public chart-index domains
      from LIVE. Not urgent; revisit before LIVE is built out for real.

## Todo application features (sample domain)
- [ ] Create / update / delete / complete Todo
- [ ] Categories, priorities, due dates
- [ ] Search, filtering, dashboard

## Future / stretch ideas
- [ ] Multi-user support
- [ ] Email notifications
- [ ] Canary releases with Argo Rollouts
- [ ] Multi-region deployment
- [ ] PostgreSQL migration
- [ ] Azure deployment comparison

## Parking lot
*(ad-hoc ideas - add here, don't stop to organize)*
-
