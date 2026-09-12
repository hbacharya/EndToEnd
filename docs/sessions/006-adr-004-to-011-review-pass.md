[← Back to session index](README.md)

# Session 006: ADR-004 to ADR-011 — Review and Simplification Pass

| Date | Tool |
| :--- | :--- |
| 2026-09-12 | Claude Code |

**Goal:** Continue the review-and-refactor pass session 005 started and
deliberately stopped short of - reviewing ADR-004 through ADR-011 for
stale detail, unnecessary cross-references, and unclear wording, and
fixing anything found along the way.

## Outcome

Reviewed and rewrote all 8 remaining ADRs (004-011), applying a consistent
set of review principles across each one:

- Strip Context down to only what's needed to motivate the Decision - no
  VM sizing figures, session-number references, or other ADR/file
  citations where the fact can just be stated directly instead.
- Never let Context pre-state or hint at the Decision itself - it should
  describe the problem (often a collision between two constraints), not
  the resolution.
- Group Decision/Alternatives/Consequences by sub-topic with bold labels
  when an ADR bundles more than one real decision (e.g. ADR-006's
  control-node vs. tooling-placement split, ADR-010's
  Bootstrap/Layout/AppProjects split).
- Rewrite dense paragraphs as short bullet points in plain English.
- Keep only references that point to concrete "how-to" information (a
  runbook's actual steps) or information a reader can't reconstruct
  on their own; drop citations whose only purpose is rationale-by-reference.

One factual inaccuracy was caught and fixed along the way: ADR-006
originally implied Ansible installs both `helm` and `kubectl` on
`qa-control-plane`. Checking the actual Ansible task files
(`argocd_bootstrap`, `argocd_apps_bootstrap`) showed only `helm` is
installed there - `kubectl` already comes bundled with k3s (the tasks
invoke `k3s kubectl`, not a standalone binary). ADR-006 was corrected, and
renamed from `ADR-006-ansible-control-node-and-tooling-placement.md` to
`ADR-006-ansible-control-node-and-helm-kubectl-placement.md` so the
filename names the actual tools - cascaded through all 10 files that
referenced the old filename, verified via `grep` afterward.

Dropping ADR-011 entirely was considered ("self-explanatory") and
rejected: its Context shows the underlying problem was fully blocking
(ArgoCD couldn't sync anything at all until this was fixed), and its
Alternatives Considered captures a real, non-obvious choice (SSH deploy
key vs. Personal Access Token vs. making the repo public) that a reader
can't reconstruct from the cluster config alone.

## Key decisions

- No new architecture/process decisions were made this session - every
  ADR's actual Decision/Consequences content was left factually and
  structurally intact, only reworded, reorganized, or corrected for
  accuracy. See ADR-004 through ADR-011 themselves for the underlying
  decisions.
- The review principles listed above are the intended default for how
  ADRs in this project get written and reviewed going forward, not a
  one-time cleanup.

## Follow-ups

- All 11 ADRs (001-011) have now been reviewed at least once for
  staleness/clarity. New ADRs should apply the review principles above
  from the start rather than needing a later pass.

## Notable learnings

- Confirmed directly against the Ansible task files that only `helm` is
  installed on `qa-control-plane` by this project's automation -
  `kubectl` is never installed there; it comes for free from the k3s
  install itself (`k3s kubectl`, with a `kubectl` symlink), a detail the
  original ADR-006 wording got wrong.

## Retrospective

**Went well:** Treated simplification requests as a prompt to verify the
underlying reasoning against the actual repo (Ansible task files, other
ADRs' content) rather than applying edits on request alone - this is how
the ADR-006 `kubectl` inaccuracy was caught. Pushed back with concrete
evidence when a proposed removal didn't hold up (dropping ADR-011
entirely, cutting a "no local fallback" consequence that turned out to be
baseline connectivity common to every alternative), rather than complying
by default.

**To improve next time:** Several ADRs went through many small rounds of
back-and-forth on the same paragraph (Context especially) before
converging. Starting each ADR with a fuller self-driven review pass
up front - as was eventually done for the later ADRs in this session -
rather than one small edit followed by many incremental corrections,
would likely converge faster.
