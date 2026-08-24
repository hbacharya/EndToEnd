# Architecture Principles

## Layers

API
Application
Domain
Infrastructure

## Dependencies

API -> Application

Infrastructure -> Application

Application -> Domain

Domain -> Nothing

## Forbidden

Domain -> EF Core
Domain -> ASP.NET
Domain -> Kafka
Domain -> Redis