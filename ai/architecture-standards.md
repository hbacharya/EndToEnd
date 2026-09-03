# Architecture Principles

## Scope

These rules apply independently to each backend application: `apps/api` and `apps/worker`.
Each has its own Domain, Application, and Infrastructure layers — layers are not shared across apps.

`apps/ui` (Vue) is a separate presentation layer and does not follow this backend layering;
it talks to `apps/api` only through its public API contract.

## Layers

API / Worker (entrypoint)
Application
Domain
Infrastructure

## Dependencies
<!-- Allowed arrows only. Domain has no outward dependencies; Infrastructure depends inward on Application (Dependency Inversion), not the reverse. -->

API -> Application
Worker -> Application
Infrastructure -> Application
Application -> Domain
Domain -> Nothing

## Forbidden
<!-- Explicit disallowed arrows, so an agent can't infer its way around the Dependencies graph above. -->

Domain -> Application
Domain -> Infrastructure
Domain -> EF Core
Domain -> ASP.NET
Domain -> Kafka
Domain -> Redis
Application -> Infrastructure
Application -> API
Application -> Worker
