# Coding Standards

## General

- Use meaningful names.
- Avoid abbreviations.
- Avoid magic strings.
- Avoid magic numbers.

## Backend (ASP.NET Core)
<!-- Applies to both apps/api and apps/worker. -->

- Use vertical slice architecture within the Application layer: group each feature's
  command/query, handler, validator, and response together (e.g. `Application/Features/<Name>/`)
  instead of by technical type. This is internal organization only — it does not change
  the layer boundaries defined in architecture-standards.md.
- Use FluentValidation.
- Use async APIs.

## Vue

- Use Composition API.
- Use TypeScript.
- Keep components focused.

## Logging

- Structured logging only.
- No string concatenation.
