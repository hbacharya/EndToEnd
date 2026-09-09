# ADR-001 Monorepo Strategy

## Context

Frontend, backend, infrastructure and documentation must evolve together.

## Decision

Use a single repository and adopt a simple branching strategy that supports "build once, deploy many".

Specifically:

- Develop new work in short-lived feature branches.
- Merge completed features into `develop` where the CI pipeline builds a single, immutable container image (or other deployable artifact).
- The same image built from `develop` is promoted to QA and then to production without rebuilding.

## Alternatives Considered

- Branch-wise image generation: build artifacts per branch/environment (e.g., build on `develop`, build again on a `qa` branch, build again on `main`/`release`).
- Per-environment rebuilds with environment-specific images generated from the same commit using different CI jobs (same source, different build-time config).

Rationale: the team evaluated both building a single immutable image and promoting it through environments vs. rebuilding per environment. The primary trade-offs are reproducibility versus flexibility and CI cost.

## Consequences

Positive:

- Reproducibility: the exact binary/image tested in QA is the same one deployed to production, reducing "works in QA but not prod" incidents.
- Faster, safer promotions: deployments become a promotion of an artifact rather than a rebuild-and-deploy workflow.
- Easier rollbacks: artifacts are immutable and can be re-deployed by tag.
- Simplified provenance and auditing: single build means a single source-of-truth artifact with clear metadata (commit, build id, provenance).

Negative:

- Requires robust CI gating on `develop`: tests, security scans, and validation must be comprehensive before promotion, since rebuilds are avoided.
- Requires runtime configuration management: environment-specific differences must be injected at deploy-time (config, secrets), increasing reliance on runtime config systems.
- Artifact storage and promotion tooling required: artifact registry, tagging and promotion workflows must be implemented.

Consequences of the alternative (branch-wise image generation):

- Pros: allows environment-specific builds (if a build must differ per environment), simpler pipelines per branch, and quicker feedback to developers when only the build changes need testing.
- Cons: increases CI runtime and storage costs, risks environmental drift (images for QA and production may differ), and makes reproducing production issues harder because the exact artifact that runs in production may not be the one tested in QA.

Overall: prefer the build-once, promote-many approach for reliability and reproducibility; use branch-wise builds only when an explicit, justified need exists (for example, when build-time differences between environments cannot be moved to runtime).
## Status

Accepted
