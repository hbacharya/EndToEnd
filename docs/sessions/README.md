# Session Notes

A session note is a short record of one focused agentic coding session —
Claude Code, Copilot, Codex, or whatever tool was used — that produced a
meaningful outcome: a decision, a piece of infrastructure, a debugging
story worth remembering. Not every session needs one; add a note when the
session's outcome or reasoning would otherwise be lost (only visible in
scrollback or an ADR's dry Decision text, with none of the "how we got
there").

## Index

| Session | Tool | Summary |
| --- | --- | --- |
| [001](001-qa-machine-setup.md) | Claude Code | QA k3s cluster VMs provisioned via Terraform + Hyper-V. |
| [002](002-adr-workflow-and-branching-strategy.md) | Claude Code | Fixed ADR-001 to cover branching + build-once-deploy-many; split promotion into a new pending ADR-003; formalized the ADR change/supersede workflow; added navigable indexes across `docs/`. |
| [003](003-qa-ansible-k3s-argocd.md) | Claude Code | Confirmed k3s and the Ansible control-node setup; bootstrapped the k3s cluster and ArgoCD via Ansible + Helm; a follow-on documentation review pass added 5 ADRs, split the Ansible runbooks three ways, converted cross-references repo-wide to real links, and added new concept/cheatsheet docs. |
| [004](004-qa-platform-ingress.md) | Claude Code | Authored (not yet applied) MetalLB, cert-manager, and ingress-nginx as ArgoCD Applications, an App-of-Apps root split by category, and an ingress for ArgoCD's own UI at `argocd-qa.local`; added ADR-009/ADR-010. |

Add a row here whenever a new session note is added, in the same change.

## When to add one

- A significant decision was made or reversed, especially if it took real
  back-and-forth to get right (ADRs capture the *decision*; the session
  note captures the *journey*, including dead ends).
- Real infrastructure was stood up or debugged (a session note is where the
  retrospective and "what to do differently next time" lives).
- Skip it for small, mechanical changes with nothing worth remembering.

## Format

- Filename: `NNN-short-kebab-case-slug.md`, three-digit sequential prefix
  (`001-`, `002-`, ...) — never reused or renumbered, matching [`docs/adr/`](../adr/)'s
  `ADR-00X` numbering.
- Header: a small `Date` / `Tool` table (`Tool` being which agentic coding
  tool ran the session: Claude Code, Copilot, Codex, etc.), followed by a
  `**Goal:**` line below it:

  ```markdown
  | Date | Tool |
  | :--- | :--- |
  | 2026-09-09 | Claude Code |

  **Goal:** ...
  ```
- Sections: `Outcome`, `Key decisions`, `Follow-ups`, `Notable learnings`,
  `Retrospective` (Went well / To improve next time). Not every section is
  required every time — omit what doesn't apply rather than padding it.
- Link out rather than duplicate: point to the ADR for a decision's full
  rationale, to [`docs/learning/`](../learning/) for a concept explained in depth, to
  [`docs/roadmap/backlog.md`](../roadmap/backlog.md) for tracked follow-up work. The session note
  itself stays a short index over all of that.

## Relationship to ADRs

A session note is never a substitute for an ADR. If a session produces an
architecture/process decision worth remembering independent of *how* it was
reached, that decision belongs in an ADR ([`docs/adr/`](../adr/)) — the session note
links to it rather than repeating its Decision/Consequences.
