[← Back to ADR index](README.md)

# ADR-001 Repository and Branching Strategy

## Context

Frontend, backend, infrastructure and documentation must evolve together, which argues
for a single repository. On top of that, the team needed a concrete branching model that
supports "build once, deploy many": each app's container image should be built exactly
once and promoted unchanged through QA and production, per [`ai/deployment-standards.md`](../../ai/deployment-standards.md).

## Decision

**1. Single repository (monorepo).**
Frontend, backend, infrastructure-as-code (Helm chart templates, Terraform, ArgoCD
Application definitions), and docs live in one repository so they can be reviewed and
versioned together.

**2. Single trunk branch: `main`.**
There are no long-lived per-environment branches (no separate `qa` branch, and no
long-lived production branch distinct from the trunk itself). `main` is the only
long-lived branch and is always the integration point for finished work.

**3. Feature branches.**
Each unit of work is developed on a short-lived feature branch cut from `main`,
merged back into `main` via PR, then deleted.

**4. Build once, deploy many.**
The container image is built and pushed **exactly once**, on every merge into `main`,
tagged with the commit SHA/build id. That same image is later promoted to QA and LIVE
unchanged.

**5. Promotion is not a branch merge.**
Which image tag is currently deployed to QA and to LIVE is deployment *state*, not
source code — it does not live as a branch or a file change in this repository. See
[ADR-002](ADR-002-deployment-promotion-via-gitops-repo.md) for how that state is tracked and promoted.

## Alternatives Considered

- **Three long-lived environment branches** (`develop`, `qa`, `main`), promoting by
  merging `develop → qa → main`. Considered, then rejected in favor of keeping a single
  branch, `main` (note: this alternative's `main` was one of three separate
  environment branches; it's unrelated to `main` as the single trunk branch named in
  the Decision above — the two just happen to share a name). Initially adopted, then
  superseded by this ADR: it made promotion a visible git action, but it: (a) risks
  app-source drift between branches if a hotfix is ever applied directly to `qa`/`main`
  without being back-merged into `develop`; and (b) couples deployment-state churn (a
  tag-bump commit on every merge) to the same branch history used for human feature
  development, which is exactly the friction this ADR avoids by keeping deployment
  state out of this repo entirely
  ([ADR-002](ADR-002-deployment-promotion-via-gitops-repo.md)).
- **Branch-wise image generation**: rebuild the image again per environment. Rejected —
  reintroduces QA/prod drift risk.
- **Per-environment rebuilds with environment-specific images** built from the same
  commit via different CI jobs. Rejected for the same reproducibility reasons.

## Consequences

Positive:

- Simplest branching model to teach and reason about — one trunk, short-lived feature
  branches, standard trunk-based development.
- No risk of application source ever diverging between environments — there is only one
  branch of app source, so "what's in QA vs. LIVE" is purely a question of which tag is
  deployed, never a question of which code is deployed.
- Reproducibility: the exact image tested in QA is the one deployed to production.

Negative:

- Environment promotion state must live somewhere that doesn't churn this repo's
  history — this is deferred to [ADR-002](ADR-002-deployment-promotion-via-gitops-repo.md) (a separate gitops repository), which is not yet
  built. Until it exists, there is no automated promotion path; promotion is manual.
- Requires robust CI gating on `main` (tests, security scans) before the image is
  built, since it is never rebuilt afterward.

## Status

Accepted
