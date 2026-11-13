[← Back to roadmap index](README.md)

# Project Roadmap & Wishlist (TODO Tracking Ledger)

A centralized ledger for tracking the implementation, architecture, DevOps plumbing, and agentic workflows for the fullstack project. Check off items as they are implemented or append new ad-hoc ideas below.

---

## 1. AI & Agentic Development
- [ ] Set up GitHub Copilot Pro harness with repository-level and path-scoped instruction files (`.github/copilot-instructions.md`, `AGENTS.md`).
- [ ] Configure `CLAUDE.md` and integrate Claude Code for autonomous multi-step agentic workflows.
- [ ] Benchmark and evaluate agentic mode capabilities (IDE agent mode vs. CLI autonomous autopilot).
- [ ] Practice end-to-end task planning, architectural decomposition, and iterative estimation with AI harnesses.

---

## 2. Frontend Development (Vue 3)
- [ ] Scaffold Vue 3 Single Page Application using Vite and TypeScript.
- [ ] Implement state management using Pinia.
- [ ] Style application components with clean, responsive, custom CSS.
- [ ] Package Vue frontend using a multi-stage Dockerfile (Nginx runtime).
- [ ] Deploy Vue frontend as a Kubernetes pod and expose via ClusterIP service.
- [ ] Implement unit and component tests with Vitest / Vue Test Utils.
- [ ] Implement end-to-end automated UI testing using Playwright.

---

## 3. Backend Development (ASP.NET Core API)
- [ ] Scaffold ASP.NET Core Web API (.NET 8/9) following Clean Architecture (Domain, Application, Infrastructure, API).
- [ ] Implement CQRS pattern for clean command/query separation (nice to have, not mandatory).
- [ ] Integrate Entity Framework Core (EF Core) with SQLite for fast local development and testing.
- [ ] Plan database provider migration path from SQLite to PostgreSQL / SQL Server for cluster deployments.
- [ ] Package ASP.NET Core API using a multi-stage Dockerfile (chiseled/non-root base images).
- [ ] Deploy ASP.NET Core API as a Kubernetes pod and expose via ClusterIP service.
- [ ] Implement strict TDD workflow with unit tests (xUnit, FluentAssertions, NSubstitute).
- [ ] Implement integration tests using `WebApplicationFactory` and Testcontainers.
- [ ] Configure API documentation with OpenAPI / Swagger / Scalar.
- [ ] Implement centralized Dependency Management and clean interface boundaries.

---

## 4. Background Services & Asynchronous Processing
- [ ] Set up background processing engine (Hangfire or TickerQ) running as a dedicated pod/service in Kubernetes.
- [ ] Implement scheduled maintenance jobs, dead-letter cleanup, and asynchronous task execution.

---

## 5. Caching, Events & Data Streaming
- [ ] Deploy Redis in Kubernetes for distributed application caching.
- [ ] Implement application-level caching strategies (cache-aside, write-through) for API endpoints.
- [ ] Deploy Apache Kafka inside Kubernetes (KRaft mode via Strimzi Operator).
- [ ] Integrate Kafka producer in ASP.NET Core API for publishing domain events.
- [ ] Integrate Kafka consumer in background worker service for event-driven workflows.

---

## 6. Authentication, Security & DevSecOps
- [ ] Implement OAuth2 and OpenID Connect (OIDC) authentication flows (Keycloak or standard IdentityServer).
- [ ] Secure ASP.NET Core API endpoints using JWT Bearer token validation.
- [ ] Integrate Static Application Security Testing (SAST) using SonarQube or Snyk in CI pipelines.
- [ ] Embed automated OWASP security dependency vulnerability checks into the build pipeline.
- [ ] Implement enterprise Secret Management (External Secrets Operator syncing from AWS Secrets Manager / Vault / Sealed Secrets).

---

## 7. Distributed Configuration & Feature Management
- [ ] Implement centralized Distributed Configurations across environments.
- [ ] Implement Feature Flags (e.g., via OpenFeature / Redis provider) for safe trunk-based feature rollouts.

---

## 8. Observability, Telemetry & Service Mesh
- [ ] Instrument ASP.NET Core API with OpenTelemetry (OTel) SDK for distributed tracing, metrics, and logs.
- [ ] Deploy OpenSearch cluster inside Kubernetes to ingest and index structured logs and traces.
- [ ] Deploy Grafana inside Kubernetes for visualizing metrics, traces, and operational dashboards.
- [ ] Deploy Linkerd Service Mesh for automated mTLS, zero-trust service communication, and traffic observability.

---

## 9. Containerization & Local Infrastructure (QA)
- [ ] Configure multi-stage Dockerfiles for all microservices.
- [ ] Set up a local Kubernetes cluster on an Ubuntu VM running in Hyper-V for QA environment testing.
- [ ] Configure Ingress Controller (NGINX / Traefik) for local domain routing and path mapping.
- [ ] Configure API Gateway routing for frontend and backend traffic consolidation.
- [ ] Manage local infrastructure dependencies using Helm charts.

---

## 10. Cloud Infrastructure & AWS Kubernetes (Production)
- [ ] Write modular Terraform scripts to provision AWS networking (VPC, subnets, NAT gateways, security groups).
- [ ] Provision AWS Elastic Kubernetes Service (EKS) cluster and node groups via Terraform.
- [ ] Configure IAM Roles for Service Accounts (IRSA) for secure cloud resource access.
- [ ] Manage Terraform remote state with S3 and DynamoDB state locking.

---

## 11. CI/CD, GitOps & Delivery
- [ ] Implement GitHub Actions CI pipeline following the "Build Once, Deploy Many" paradigm.
- [ ] Run linting, SAST, unit/integration tests, and automated Playwright UI tests in CI before artifact publication.
- [ ] Publish immutable semantic versioned container images to container registry (GHCR / ECR).
- [ ] Structure Kubernetes manifests using Kustomize (`base`, `environments/local-qa`, `environments/aws-prod`).
- [ ] Deploy and configure Argo CD inside Kubernetes to manage GitOps synchronization.
- [ ] Implement automated deployment to local QA environment on CI completion.
- [ ] Implement gated manual approval promotion workflow for AWS Production releases.
- [ ] Configure Blue/Green or Canary progressive deployment strategies using Argo Rollouts.
- [ ] (Optional) Evaluate local CI build tools like TeamCity if needed.

---

## 12. Architecture Documentation & Design
- [ ] Create Software Design Document (SDD) and Architecture Decision Records (ADRs).
- [ ] Document system architecture, C4 container views, and Kafka event sequence diagrams using Mermaid.js.

---

## 13. Backlog & Quick Scratchpad
- [ ] *(Add your ad-hoc ideas, thoughts, and new discoveries here)*