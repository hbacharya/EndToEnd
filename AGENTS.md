# AI Engineering Guidance

## Project Purpose

This repository is a learning project intended to simulate an enterprise-grade software platform.

The application domain is a Todo Management System.

The focus is on modern software engineering practices and agentic coding.

---

## Technology Stack

Frontend: Vue 3, TypeScript
Backend: ASP.NET Core, EF Core, SQLite
Infrastructure: Docker, Kubernetes, ArgoCD, Terraform
Observability: OpenTelemetry, Grafana, OpenSearch
Messaging: Kafka
Caching: Redis
Testing: xUnit, Playwright
Authentication: OAuth 2.0, OpenID Connect

---

## Non-Negotiable Rules
<!-- Apply on every task, regardless of scope. Full detail is in the files referenced below. -->

- Never hardcode credentials, connection strings, or environment-specific URLs.
- Domain layer must have zero dependencies on frameworks (EF Core, ASP.NET, Kafka, Redis) or on Application/Infrastructure code.
- Application layer must depend only on interfaces it defines, never directly on Infrastructure, API, or Worker code.
- Every API endpoint must return standard ProblemDetails for errors; never leak stack traces or internal exception details.
- Validate all user input; never build SQL via string concatenation.
- Every Dockerfile must support immutable image builds for "Build Once, Deploy Many".
- Never run `git commit` or `git push`, or create pull requests, even if asked to wrap up or a commit seems due. The developer handles all commits and pull requests; leave changes uncommitted.
- Never access the output of any tool whose license terms do not permit AI use; if in doubt, avoid it. This covers every route, including MCP, web APIs, web pages, scan or build output, and pasted results.
- Verify a tool's license terms before setting up any automated hook or workflow that uses it.

---

## Detailed Standards
<!-- Consult the file relevant to the current task. -->

- Architecture layers, dependency rules, per-app scope: `ai/architecture-standards.md`
- Coding conventions, backend and frontend: `ai/coding-standards.md`
- Testing requirements and test folder layout: `ai/testing-standards.md`
- Full security standards (auth, logging, containers, messaging): `ai/security-standards.md`
- Deployment, infrastructure, and CI/CD standards: `ai/deployment-standards.md`

---

## Documentation Requirements

Every major feature should include:

- Architecture update
- ADR if required
- Mermaid diagram when applicable
