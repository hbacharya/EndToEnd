# Testing Standards

## Scope
<!-- Per-app tests use mocks/in-process hosts and run in every CI build. Root-level tests run against a real deployed instance (real DB, Kafka, Redis) and typically run post-deploy in CI/CD. -->

## Unit Tests

- Test business logic only.
- Mock external dependencies.
- Use xUnit.
- Location: `apps/*/tests`.

## Integration Tests (per-app)

- Test API endpoints (apps/api) and message handling (apps/worker) using an in-process
  test host (e.g. WebApplicationFactory) with a local test database.
- Mock Kafka/Redis where a real broker/cache isn't available locally.
- Location: `apps/*/tests`.

## Integration Tests (root — real deployed system)

- Test cross-service behavior against a real running deployment: real database, real Kafka,
  real Redis, real HTTP calls between apps/api and apps/worker. No mocks.
- Location: `tests/integration`.

## UI Tests

- Cover critical workflows.
- Cover authentication.
- Use Playwright.
- `apps/ui/tests/e2e`: UI-focused E2E for fast dev-loop feedback (mocked or locally-run API).
- `tests/playwright`: true E2E against the real deployed system, covering critical user journeys.

## TDD Process

1. Write failing test.
2. Write minimal code.
3. Pass test.
4. Refactor.
