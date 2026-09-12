[← Back to session index](README.md)

# Session 002: Branching Strategy, Deployment Promotion, and the ADR Workflow

| Date | Tool |
| :--- | :--- |
| 2026-09-09 | Claude Code |

**Goal:** Fix `docs/adr/ADR-001-monorepo.md`, which only captured the monorepo
decision, to also capture the branching strategy and "build once, deploy
many" flow the team had actually settled on — then formalize how ADRs get
changed going forward.

## Outcome

- Renamed and rewrote ADR-001 to cover monorepo + branching strategy as one
  decision. Went through two iterations in-session as the branching model
  itself was reconsidered (see Key decisions) — acceptable because nothing
  had been built against the earlier draft yet.
- Added [`docs/adr/ADR-002-deployment-promotion-via-gitops-repo.md`](../adr/ADR-002-deployment-promotion-via-gitops-repo.md), status
  **Pending** — the deployment-promotion mechanism, deliberately split out
  from ADR-001 since it's a separate decision blocked on infrastructure not
  built yet.
- Added [`docs/adr/README.md`](../adr/README.md) documenting ADR status values and the
  supersede-don't-rewrite workflow.
- Added [`docs/sessions/README.md`](README.md) for the same reason, for this folder.
- Updated [`ai/deployment-standards.md`](../../ai/deployment-standards.md)'s CI/CD Flow and Folder Map sections
  to match the final decision and to link to both ADRs instead of
  re-describing their rationale inline.
- Added linked index tables to [`docs/adr/README.md`](../adr/README.md), [`docs/sessions/README.md`](README.md),
  and (as an already-existing index) [`docs/learning/README.md`](../learning/README.md), each with a
  reminder to add a row in the same change that adds a new file — GitHub
  renders a folder's `README.md` as its landing page, so this doubles as
  real navigation. Added [`docs/roadmap/README.md`](../roadmap/README.md) (didn't exist) with the
  same pattern for its 6 files.
- Made session notes tool-agnostic: added a `Tool` field/column
  (Claude Code, Copilot, Codex, ...) into both existing session files and
  the template, since the same conventions will likely be reused with a
  different agentic coding tool later.

## Key decisions

- **Branching: single trunk (`develop`), not three long-lived environment
  branches.** A `develop`/`qa`/`main` model (promotion via
  `develop → qa → main` merges) was drafted first, then reconsidered and
  rejected: it risks app-source drift if a hotfix ever lands directly on
  `qa`/`main` without being back-merged, and it couples CI's promotion
  commits to the same branch history used for human feature work.
- **Deployment-promotion state lives outside the app repo.** Which image tag
  is currently deployed per environment is tracked in a separate, future
  `todo-gitops` repository ([ADR-002](../adr/ADR-002-deployment-promotion-via-gitops-repo.md)), not as a file change in this repo —
  this is the standard GitOps pattern (Argo CD's own docs recommend it) and
  avoids CI committing on every merge to whatever branch holds app source.
- **Concurrent-promotion race, handled up front rather than deferred.** Two
  `develop` merges finishing CI close together could race writing the same
  gitops-repo file. Decision: a per-environment CI concurrency queue (runs
  serialized in merge order) plus idempotent read-modify-write commits
  (fetch latest, set the tag field, retry on push rejection) rather than a
  diff/patch — safe to retry, always converges to the latest merge's tag.
- **ADR lifecycle: supersede, don't rewrite.** Once an ADR is genuinely
  `Accepted` and acted on, a later change must be a new ADR that references
  and supersedes it, with only the old ADR's `Status` line edited
  afterward. In-session rewrites of ADR-001 itself were fine only because
  it was still a draft with nothing built against it yet.
- **Cross-referencing ADRs from living docs (`ai/*.md`) is preferred** over
  duplicating their rationale — one source of truth for "why". The
  accepted tradeoff: whoever supersedes an ADR must manually grep the repo
  for the old ADR's number/filename and update every reference in the same
  change; no automated staleness check exists yet (not justified at this
  repo's size).

## Follow-ups (see [ADR-002's own ToDo list](../adr/ADR-002-deployment-promotion-via-gitops-repo.md#todo-before-this-can-move-to-accepted) for the full detail)

- Create the `todo-gitops` repository and its `qa/values.yaml` /
  `live/values.yaml` / ArgoCD `Application` manifests.
- Point this repo's `infrastructure/argocd/` manifests at it.
- Build the CI job that writes the tag to the gitops repo (concurrency
  queue + fetch/retry), and the manual-approval LIVE-promotion job.
- Scope a bot credential with write access limited to the gitops repo.
- Document the local multi-repo dev/agent setup (clone both repos as
  siblings, `claude --add-dir ../todo-gitops`) once the second repo exists.

## Notable learnings

- GitOps best practice separates the application-source repo from the
  deployment-manifest repo specifically to keep CI's automated commits from
  polluting/colliding with human development history — this is Argo CD's
  own documented recommendation, not a project-specific workaround.
- The race-condition pattern used here (serialize via a concurrency queue,
  make each write an idempotent read-modify-write with retry-on-conflict)
  is the same approach tools like Flux's image-automation-controller and
  Argo CD Image Updater use internally.
- An ADR's value comes from being an immutable record of "why," not a
  living document — treating `Status` as the only mutable field is what
  makes `git log` on an ADR file meaningful later.

## Retrospective

**Went well:** caught that the original ADR-001 only covered the monorepo
half of the decision, not the branching/CI half that had actually been
agreed; treated the concurrent-write race and multi-repo tooling questions
as real design gaps instead of hand-waving past them; split the "not yet
built" promotion mechanism into its own `Pending` ADR instead of marking
the whole thing `Accepted` prematurely.

**To improve next time:** decide the ADR-change workflow (supersede vs.
rewrite) *before* iterating on a decision in place, rather than after —
this session only avoided a problem because nothing had been built against
the early drafts yet.
