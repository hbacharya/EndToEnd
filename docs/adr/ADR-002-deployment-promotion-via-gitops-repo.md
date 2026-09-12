[← Back to ADR index](README.md)

# ADR-002 Deployment Promotion via a Separate GitOps Repository

## Context

[ADR-001](ADR-001-repository-and-branching-strategy.md) establishes a single-trunk branching model for application source: the
container image is built exactly once, on every merge to `main`, and that same image
is meant to be promoted unchanged to QA and then LIVE ("build once, deploy many").

That still leaves a question [ADR-001](ADR-001-repository-and-branching-strategy.md) deliberately did not answer: where does the record
of "which image tag is currently deployed to QA" and "which image tag is currently
deployed to LIVE" live, and how does it get updated? Storing that in the app repo causes
CI to commit on every merge, which either pollutes `main`'s history (if colocated on
the trunk) or forces a long-lived environment-branch model with its own drift risks
(the alternative [ADR-001](ADR-001-repository-and-branching-strategy.md) rejected). We also need ArgoCD to watch deployment state that's
decoupled from app-source commit history, and we need concurrent promotions (two
`main` merges finishing CI around the same time) to converge correctly instead of
racing.

## Decision

- Create a separate, small repository (working name: `todo-gitops`) holding only
  per-environment Helm values (`qa/values.yaml`, `live/values.yaml`) and the ArgoCD
  `Application` manifests that point at them. Only CI/automation writes to it — no
  human feature development happens there.
- On every merge to `main` in the app repo, CI builds and pushes the image once
  (as decided in [ADR-001](ADR-001-repository-and-branching-strategy.md)), then commits the new tag into `qa/values.yaml` in the
  gitops repo. ArgoCD watches the gitops repo and auto-syncs QA from it.
- Promotion to LIVE is a manual-approval job that copies the already-verified QA tag
  into `live/values.yaml` in the gitops repo, including provisioning the EKS cluster
  first if it isn't already running (LIVE is temporary/on-demand). ArgoCD watches and
  syncs LIVE from it. LIVE never triggers its own image build.
- Concurrent writes to the gitops repo are handled by:
  1. A per-environment concurrency queue (e.g. a GitHub Actions `concurrency:` group
     per environment, `cancel-in-progress: false`), so promotion jobs targeting the
     same environment path run one at a time, in the order their source merges
     happened, instead of racing.
  2. Each write is a read-modify-write (fetch latest, set the `image.tag` field,
     commit, push), not a diff/patch — so if a push is rejected as non-fast-forward,
     re-fetching and retrying is always safe and simply converges to the latest
     merge's tag, with no manual conflict resolution.

## Alternatives Considered

- Keep deployment state in the app repo (either on the single trunk or on long-lived
  environment branches) — rejected in [ADR-001](ADR-001-repository-and-branching-strategy.md) for coupling deployment-state churn to
  app-source history.
- Argo CD Image Updater (ArgoCD watches the container registry directly and updates the
  running image without an explicit git commit) — worth reconsidering later for QA
  specifically, since QA promotion could reasonably be less strictly audited than LIVE.
  Not chosen as the initial approach, so that QA promotion stays git-auditable the same
  way LIVE promotion is.

## Consequences

Positive:

- The app repo's history stays clean — only human commits, no CI noise.
- Deployment promotion is independently auditable in its own repo, separate from
  feature development.
- The app repo can safely stay a single trunk ([ADR-001](ADR-001-repository-and-branching-strategy.md)) with no source-drift risk.

Negative:

- A second repository to create, secure, and maintain.
- CI needs cross-repo authentication (a bot credential with write access to the gitops
  repo only).
- The promotion race-handling (queue + fetch/retry) is real implementation work, not
  just a policy statement — it has to be built and tested, not assumed to work.
- Local development and agentic coding sessions that need to touch both repos (e.g. to
  inspect or hand-edit a values file) need an explicit multi-repo setup, since a single
  Claude Code session's working directory is normally just the app repo.

## ToDo (before this can move to Accepted)

- [ ] Create the `todo-gitops` repository.
- [ ] Define its layout: `qa/values.yaml`, `live/values.yaml`, ArgoCD `Application`
      manifests.
- [ ] Update this repo's ArgoCD Application manifests (`infrastructure/argocd/`) to
      point at the gitops repo instead of this repo's Helm values.
- [ ] Add the CI job (on `main` merge) that builds+pushes the image, then writes the
      tag to `qa/values.yaml` in the gitops repo, with the concurrency queue and
      fetch/retry-on-conflict behavior described above.
- [ ] Add the manual-approval job that promotes QA's verified tag into
      `live/values.yaml`.
- [ ] Scope and issue a bot credential (deploy key or PAT) with write access limited to
      the gitops repo only.
- [ ] Document local multi-repo dev/agent setup — clone both repos as siblings and use
      `claude --add-dir ../todo-gitops` (or the project's default-directories setting)
      so a single Claude Code session can read/edit both repos — in a dev-setup doc or
      runbook.

## Status

Pending
