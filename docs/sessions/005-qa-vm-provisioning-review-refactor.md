[← Back to session index](README.md)

# Session 005: QA VM Provisioning — Review and Refactor Pass

| Date | Tool |
| :--- | :--- |
| 2026-09-11 | Claude Code |

**Goal:** Review, with fresh eyes, the documentation produced across
sessions 001-004 (repo structure, ADRs, runbooks, concept docs) rather than
just trusting what got written along the way - starting from ADR-001
forward, fixing anything stale/contradictory/under-explained, and using the
review as a deliberate chance to understand the underlying concepts more
deeply rather than just polishing prose.

## Outcome

A long, incremental review-and-refactor pass, done one small change at a
time with discussion before each structural edit rather than in large
batches. Covered ADR-001 through ADR-003, the `terraform.md` and
`qa-vm-provisioning.md` concept docs, the `qa-terraform.md` runbook, and
added a new documentation area (`docs/troubleshooting/`). Stopped before
ADR-004 onward, by design - see "Follow-ups."

## Key decisions

- **ADR index gained a `Category` column** (`Process/Workflow`,
  `Platform/Infra`, `App/Domain Architecture`) and a separate
  `Superseded By` column (previously folded into free-text `Status`) - see
  [`docs/adr/README.md`](../adr/README.md). Tested against all 11 existing
  ADRs before adopting; a plain `Tool` axis was considered and rejected
  since almost every infra ADR here is simultaneously a tool choice and an
  architecture decision.
- **ADR-002 and ADR-003 were deliberately swapped** (ADR-002 is now
  "Deployment Promotion via GitOps Repo", ADR-003 is now "QA VM Golden
  Image Source") so the two process/workflow decisions (001, 002) sit
  adjacent - an explicit, acknowledged one-time exception to "numbers are
  never renumbered," done because 13 cross-references needed fixing by
  hand regardless and the user made the call knowingly.
- **`hyperv.md`, `cloud-init.md`, and `windows-vm-image-tooling.md` merged
  into one new file**, [`qa-vm-provisioning.md`](../learning/concepts/qa-vm-provisioning.md) -
  all three exist only to serve one narrow, non-domain goal (getting a QA
  VM to exist), even though each was originally written to read as
  generally reusable. "Differencing disks" was pulled out of a buried
  three-way bullet into its own linkable subsection in the process.
- **Runbook "known gotchas" split by kind, not deleted wholesale**: ongoing
  provider/schema constraints (still true today, would resurface for
  anyone editing the code) moved to inline comments in the actual `.tf`
  files; genuinely historical/operational incidents moved to a new
  [`docs/troubleshooting/`](../troubleshooting/README.md) folder (index +
  one file per issue, matching every other `docs/` folder's convention).
  [`docs/runbooks/README.md`](../runbooks/README.md)'s own definition of a
  runbook was updated to drop "gotchas" accordingly.
- **`terraform.md` rewritten around real, grounded examples** - every
  building-block term (Provider, Resource, Data source, Module, Variable,
  Local, Output, Template, Provisioner, Dependencies) now shows a real HCL
  snippet pulled from this repo's actual code, not an invented one; added
  `Workspace` (not used in this project - QA/LIVE differ too much in
  underlying infra for one shared config to make sense) and a note on why
  remote state backends are standard practice beyond solo/local use.
- **Root `README.md` gained a documentation index table** linking to all
  seven `docs/` areas by their actual `README.md` files (never bare folder
  links - those don't resolve in non-GitHub Markdown viewers).

## Follow-ups

See [`docs/roadmap/backlog.md`](../roadmap/backlog.md). Notably:
- **ADR-004 onward not yet reviewed** - next session's starting point.
- **Still outstanding from early in this session, never circled back to**:
  a short note in `docs/adr/README.md` distinguishing a "deliberately
  deferred forward-reference" link (like ADR-001 -> ADR-002) from a
  "superseded by" link - flagged as a real gap, then lost track of across
  a very long session.
- `docs/learning/concepts/k3s.md` not yet reviewed against `ADR-004`.
- Evaluate Terraform Workspaces if LIVE ever needs multiple instances of
  itself (added to backlog).

## Notable learnings

- **`grip` has a real, upstream-acknowledged CSS bug**: its rendered page's
  table borders (and other `var()`-based styling) can silently fail because
  the served `<html>` tag lacks the `data-color-mode` attribute GitHub's
  real page sets, and there's a separate startup-race condition where the
  very first page load can 404 a CSS asset before the server's fully warmed
  up - explaining why a broken-looking render sometimes "fixes itself" on
  a later request. Confirmed via direct `curl`/inspection, not guessed.
- **VS Code's built-in Markdown preview and a same-named extension command
  can silently collide** - "Open Preview to the Side" exists both as a
  built-in command and as a Markdown Preview Enhanced command; triggering
  the wrong one from a generic context menu can leave you using the
  built-in preview (no "Open in Browser") while believing you installed
  and are using the extension.
- **A viewer's TTS/browser-extension workflow only works in a genuine
  browser tab**, not a VS Code webview panel - this is *why* a local
  Markdown server (grip, then `markserv`) mattered here, beyond just
  aesthetics.
- **`npm list -g` is the fast way to confirm whether a package actually
  installed**, rather than assuming a `command not found` means a PATH
  problem - in this session it turned out `markserv` had simply never been
  installed at all, not a PATH misconfiguration as first suspected.

## Retrospective

**Went well:** verifying against the actual repo/code before asserting
anything, throughout - curling grip's real output instead of guessing at
its CSS bug, reading the real `.tf` files before writing every `terraform.md`
example, grepping for every cross-reference before any rename/move (13
files for the ADR swap, 6 for the hyperv/cloud-init merge, 6 again for the
case-study move) and verifying zero stale links afterward each time. Giving
real pushback when a proposal seemed off rather than reflexive agreement -
e.g. against demoting ADR-002 as "less significant," and initially against
merging `hyperv.md`/`cloud-init.md`/`windows-vm-image-tooling.md` wholesale
until re-checking the evidence (only 5 cross-references, not many) showed
the cost was much lower than first assumed.

**To improve next time:** the local doc-viewing tooling side-quest (grip,
then `markserv`, VS Code tasks, port conflicts, a CSS bug diagnosis) ended
up consuming a large share of this session relative to the actual
documentation review it was meant to support - worth treating personal
viewer setup as a one-time task to knock out before starting a review
session, not something to debug interleaved with it. Also lost track of
one flagged item (the ADR README's deferred-vs-superseded note) across the
session's length - worth keeping a visible running list of "still open"
items during a long incremental review, rather than trusting memory alone.
