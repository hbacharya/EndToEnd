# AI Engineering Guidance

## Project Purpose

This repository is a learning project intended to simulate an enterprise-grade software platform.

The application domain is a Todo Management System.

The focus is on modern software engineering practices and agentic coding.

---

## Technology Stack

Frontend:
- Vue 3
- TypeScript

Backend:
- ASP.NET Core
- EF Core
- SQLite

Infrastructure:
- Docker
- Kubernetes
- ArgoCD
- Terraform

Observability:
- OpenTelemetry
- Grafana
- OpenSearch

Messaging:
- Kafka

Caching:
- Redis

Testing:
- xUnit
- Playwright

Authentication:
- OAuth 2.0
- OpenID Connect

---

## Workflow Rules
- Never hardcode credentials, connection strings, or environment-specific URLs.
- Ensure every API endpoint returns standard ProblemDetails for errors.
- Every Dockerfile must support immutable image builds for "Build Once, Deploy Many".

---

## Architecture Principles

- Use Clean Architecture.
- Keep business logic inside Application layer.
- Keep Domain layer free from framework dependencies.
- Infrastructure should contain external integrations.
- API layer should remain thin.

---

## Coding Principles

- Prefer readability over cleverness.
- Avoid premature optimization.
- Use dependency injection.
- Follow SOLID principles.
- Keep methods small.

---

## Testing Requirements

- TDD preferred.
- Every feature requires unit tests.
- Integration tests for critical workflows.
- UI tests for major user journeys.

---

## Security Requirements

- No secrets in source control.
- Validate all user input.
- Follow OWASP recommendations.
- Use least privilege access.

---

## Documentation Requirements

Every major feature should include:

- Architecture update
- ADR if required
- Mermaid diagram when applicable