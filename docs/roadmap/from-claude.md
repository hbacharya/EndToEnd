[← Back to roadmap index](README.md)

# Backlog / Wishlist

Running list of things to add once the current sprint's hello-world / infra skeleton
is deployed end-to-end. Add new ideas under "Parking Lot" as they come to mind —
don't stop to organize, just capture them.

## App & backend
- [ ] EF Core with SQLite for persistence
- [ ] Clean Architecture layering (Domain / Application / Infrastructure / API)
- [ ] OAuth / OpenID Connect auth for API + SPA
- [ ] Background service (Hangfire or TickerQ) for a scheduled/async job
- [ ] Kafka producer/consumer use case
- [ ] API documentation (OpenAPI/Swagger)
- [ ] Application caching with Redis

## Frontend
- [ ] Vue 3 Composition API + Pinia + Vue Router structure
- [ ] Basic CSS/styling pass
- [ ] Component tests (Vitest)

## Testing
- [ ] Unit tests, backend and frontend (TDD)
- [ ] Integration tests, backend and frontend
- [ ] Automated UI testing with Playwright

## CI/CD
- [ ] GitHub Actions pipeline: build once, deploy many
- [ ] Blue-green deployment strategy
- [ ] SAST integration (SonarQube or Snyk)
- [ ] Container image scanning (e.g. Trivy)
- [ ] Basic OWASP security checks as part of the build
- [ ] Decide if a local build tool (TeamCity) is actually needed

## Kubernetes & platform
- [ ] Local k8s cluster (k3s on Ubuntu/Hyper-V) for QA deployment
- [ ] AWS Kubernetes (EKS) deployment
- [ ] Terraform for AWS infrastructure
- [ ] ArgoCD in-cluster (GitOps)
- [ ] Ingress
- [ ] API Gateway
- [ ] Helm vs Kustomize decision, then apply consistently
- [ ] Secret management (k8s Secrets → Vault/AWS Secrets Manager later)
- [ ] Distributed configuration
- [ ] Feature flags
- [ ] Linkerd (service mesh) — stretch, once everything else is stable
- [ ] cert-manager for TLS on ingress

## Observability
- [ ] OpenTelemetry instrumentation (frontend + backend)
- [ ] OpenSearch for logs/traces
- [ ] Grafana dashboards
- [ ] Structured logging correlated with OTel trace IDs

## Docs & process
- [ ] Software design / architecture document
- [ ] Mermaid diagrams (C4 context + container)
- [ ] Sprint-by-sprint planning/estimation notes

## Parking Lot
- [ ]
