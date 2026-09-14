[← Back to docs index](../../README.md)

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
| [002](002-adr-workflow-and-branching-strategy.md) | Claude Code | Fixed ADR-001 to cover branching + build-once-deploy-many; split promotion into a new pending ADR-002; formalized the ADR change/supersede workflow; added navigable indexes across `docs/`. |
| [003](003-qa-ansible-k3s-argocd.md) | Claude Code | Confirmed k3s and the Ansible control-node setup; bootstrapped the k3s cluster and ArgoCD via Ansible + Helm; a follow-on documentation review pass added 5 ADRs, split the Ansible runbooks three ways, converted cross-references repo-wide to real links, and added new concept/cheatsheet docs. |
| [004](004-qa-platform-ingress.md) | Claude Code | Authored (not yet applied) MetalLB, cert-manager, and ingress-nginx as ArgoCD Applications, an App-of-Apps root split by category, and an ingress for ArgoCD's own UI at `argocd-qa.local`; added ADR-009/ADR-010. |
| [005](005-qa-vm-provisioning-review-refactor.md) | Claude Code | Reviewed ADR-001-003, swapped ADR-002/003 numbering, added Category/Superseded-By columns to the ADR index, merged three concept docs into `qa-vm-provisioning.md`, rewrote `terraform.md` with grounded examples, split runbook "known gotchas" into code comments + a new `docs/troubleshooting/` folder, and added a documentation index to the root `README.md`. |
| [006](006-adr-004-to-011-review-pass.md) | Claude Code | Reviewed and simplified ADR-004 through ADR-011: trimmed unnecessary context/references, grouped multi-part decisions, corrected a factual error in ADR-006 (kubectl is bundled with k3s, not separately installed) and renamed its file accordingly. |
| [007](007-docs-navigation-and-kubernetes-concepts.md) | Claude Code | Added back-to-index navigation links across `docs/`, added a destroy-only `qa-teardown.md` runbook, and rebuilt `docs/learning/concepts/kubernetes.md` into a full interactive reference (Control Plane, Workloads, Service/Ingress networking, Storage, ConfigMap/Secret, scheduling, autoscaling, probes) driven by iterative Q&A. |
| [008](008-gitops-toolchain-concepts-and-tls-split.md) | Claude Code | Rewrote `ansible.md`/`helm.md`/`argocd.md` (catching `argocd.md` significantly out of date against the real App-of-Apps setup); split PKI/TLS fundamentals out of `cert-manager.md` into a new `tls.md`; added `ingress-nginx.md`/`metallb.md`; decided Kustomize now owns this project's own app deployment while Helm stays for public/vendor charts. |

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
