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

Two constraints decide where the deployment manifests live:

- This project's own apps are packaged with Kustomize, not Helm.
- ArgoCD fetches a remote Kustomize base with the credential of the repository it is
  building, and the [ADR-011](ADR-011-argocd-private-repo-access-via-deploy-key.md)
  deploy keys are valid for one repository each.

## Decision

**Layout.** A separate repository, `todo-gitops`, holds everything ArgoCD needs for the
`todo-*` apps: the Kustomize base, the per-environment overlays and one ArgoCD
`Application` per app. The app repo holds a single `Application`, `todo-apps-qa`, which
points at those.

**Ownership.** People edit the manifests. CI writes only the image tag (`newTag`) in an
overlay.

**QA promotion.** On a merge to `main`, CI builds each image once (as decided in
[ADR-001](ADR-001-repository-and-branching-strategy.md)), scans it, pushes it to
ghcr.io tagged with the commit SHA, then commits that SHA into the QA overlays. ArgoCD
watches `todo-gitops` and auto-syncs QA from it.

CI runs only when a change touches an app (`apps/api`, `apps/ui`), the workflow or the
promotion script. Other merges produce no image and leave QA on its current one. A
change to either app builds both.

**LIVE promotion.** A manually approved job copies the tag already verified in QA into
the LIVE overlay, provisioning the EKS cluster first if it isn't already running (LIVE
is temporary/on-demand). ArgoCD syncs LIVE from it. LIVE never builds an image.

**Concurrent writes.**

1. Runs on `main` share one GitHub Actions concurrency group and are not cancelled once
   started, so they never run at the same time. If several are waiting, only the newest
   is kept. The LIVE job gets its own group.
2. Each write fetches the latest `todo-gitops`, sets the tag, commits and pushes. A
   rejected push is retried from a fresh fetch, so no manual conflict resolution is
   needed.

**Credentials.** One SSH deploy key per purpose, each limited to `todo-gitops`: a
read-write key held as a GitHub Actions secret for CI, and a read-only key held in the
cluster for ArgoCD.

**One host per environment.** The UI is served at `/` and the API at `/api` of the same
host. The UI calls the API with relative URLs, so its image contains no
environment-specific address.

## Alternatives Considered

- Keep deployment state in the app repo (on the single trunk, in a Kustomize overlay, or
  on long-lived environment branches) — rejected in
  [ADR-001](ADR-001-repository-and-branching-strategy.md) for coupling deployment-state
  churn to app-source history.
- Kustomize base in the app repo, overlays in `todo-gitops` — keeps the manifests next
  to the code, but needs one broader credential that can read both repositories.
- Argo CD Image Updater (ArgoCD watches the container registry directly and updates the
  running image without an explicit git commit) — worth reconsidering later for QA
  specifically, since QA promotion could reasonably be less strictly audited than LIVE.
  Not chosen as the initial approach, so that QA promotion stays git-auditable the same
  way LIVE promotion is, with one component fewer to run.

## Consequences

Positive:

- The app repo's history stays clean — only human commits, no CI noise.
- `todo-gitops` history records what was deployed and when, separately from feature
  development.
- The app repo can safely stay a single trunk ([ADR-001](ADR-001-repository-and-branching-strategy.md)) with no source-drift risk.
- Each ArgoCD repository credential stays read-only and limited to one repository.

Negative:

- A second repository to create, secure, and maintain.
- A change that needs both code and manifests takes a commit in each repository.
- Anyone holding the CI write key can change what ArgoCD deploys. The `Application`s
  use the `default` AppProject
  ([ADR-010](ADR-010-argocd-app-of-apps-structure.md)), which does not limit
  namespaces or resource kinds, so that key is close to cluster-admin.
- Each cluster needs two hand-made secrets: the ArgoCD key and an image pull secret,
  whose token expires and must be renewed.
- Re-running an older `main` workflow moves QA back to that commit, which can happen by
  accident.
- The promotion race-handling (queue + fetch/retry) is code to maintain and test.
- Local development and agentic coding sessions that need to touch both repos need an
  explicit multi-repo setup, since a session's working directory is normally just the
  app repo.

## Open Questions

**How to roll QA back (decision pending).**

- Re-run the CI run of an earlier `main` commit. Nobody edits `todo-gitops` by hand, but
  it rebuilds the image and overwrites the same SHA tag (against "build once"), the
  vulnerability scan can fail on newly published findings, and GitHub allows a re-run
  for only 30 days. This is the interim method.
- Revert the `qa: deploy <sha>` commit in `todo-gitops`. It redeploys the image already
  built and holds until the next merge to `main`, but a person changes the image tag,
  which is otherwise left to CI.

## ToDo (before this can move to Accepted)

- [x] Create the `todo-gitops` repository.
- [x] Define its layout: Kustomize base and overlays, ArgoCD `Application` manifests.
- [x] Point this repo's ArgoCD manifests (`infrastructure/argocd/`) at `todo-gitops`.
- [x] Add the CI job that builds and pushes the images on a `main` merge, then writes the
      tag to the QA overlays.
- [x] Issue the CI deploy key with write access limited to `todo-gitops`.
- [x] A merge to `main` builds, pushes and promotes successfully.
- [x] `todo-api` and `todo-ui` are Synced and Healthy in QA.
- [ ] Add the manually approved LIVE promotion job.
- [ ] Decide the rollback method (see Open Questions).
- [ ] Document local multi-repo dev/agent setup — clone both repos as siblings and use
      `claude --add-dir ../todo-gitops` (or the project's default-directories setting)
      so a single Claude Code session can read/edit both repos — in a dev-setup doc or
      runbook.

## Status

Pending
