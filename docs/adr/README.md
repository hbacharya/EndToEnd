[← Back to docs index](../../README.md)

# Architecture Decision Records

This folder records significant architecture/process decisions and the reasoning behind
them. While an ADR is Proposed or Pending, it can be edited in place. Once it is
Accepted, its Context/Decision/Consequences are never edited to reflect a later change
of mind — only its `Status` line changes. If an accepted decision needs to change, write
a new ADR instead of rewriting the old one; the old one stays as history.

## Index

| ADR | Title | Category | Status | Superseded By |
| --- | --- | --- | --- | --- |
| [ADR-001](ADR-001-repository-and-branching-strategy.md) | Repository and Branching Strategy | Process/Workflow | Accepted | — |
| [ADR-002](ADR-002-deployment-promotion-via-gitops-repo.md) | Deployment Promotion via a Separate GitOps Repository | Process/Workflow | Pending | — |
| [ADR-003](ADR-003-qa-golden-image-source.md) | QA VM Golden Image Source | Platform/Infra | Accepted | — |
| [ADR-004](ADR-004-qa-kubernetes-distribution-k3s.md) | QA Kubernetes Distribution (k3s, Not kubeadm) | Platform/Infra | Accepted | — |
| [ADR-005](ADR-005-k3s-traefik-servicelb-disabled.md) | Disable k3s's Bundled Traefik and ServiceLB | Platform/Infra | Accepted | — |
| [ADR-006](ADR-006-ansible-control-node-and-helm-kubectl-placement.md) | Ansible Control Node and Helm/kubectl Placement | Platform/Infra | Accepted | — |
| [ADR-007](ADR-007-ansible-ssh-auth-via-agent.md) | SSH Authentication for Ansible (ssh-agent, Reusing the Existing Key) | Platform/Infra | Accepted | — |
| [ADR-008](ADR-008-argocd-qa-sizing-and-disabled-components.md) | ArgoCD QA Resource Sizing and Disabled Components | Platform/Infra | Accepted | — |
| [ADR-009](ADR-009-ingress-nginx-exposure-via-metallb.md) | Expose ingress-nginx via MetalLB, Not NodePort | Platform/Infra | Accepted | — |
| [ADR-010](ADR-010-argocd-app-of-apps-structure.md) | ArgoCD App-of-Apps Structure | Platform/Infra | Accepted | — |
| [ADR-011](ADR-011-argocd-private-repo-access-via-deploy-key.md) | ArgoCD Private Repo Access via SSH Deploy Key | Platform/Infra | Accepted | — |
Add a row here whenever a new ADR is added (with its Category), and update the Status
column — plus the Superseded By column and a strikethrough on the Title — whenever an
ADR is superseded, in the same change, not as a follow-up.

## Categories

- **Process/Workflow** — how the team and repository operate: branching, promotion,
  review/change process. Not tied to any specific tool.
- **Platform/Infrastructure** — the QA/LIVE platform build-out: Kubernetes distribution,
  cluster bootstrap, GitOps tooling, networking, TLS. Currently the largest category,
  since the project is still in infrastructure build-out phase.
- **App/Domain Architecture** — backend/frontend design decisions for the Todo
  application itself (e.g. CQRS approach, event schemas, data layer strategy). None yet.

A category is assigned once, in this table only, when the ADR is added — it isn't
duplicated inside the ADR file itself, and doesn't change later even if the ADR is
superseded.

## Status values

- **Proposed** — under discussion, not yet decided.
- **Accepted** — decided, and actionable/true now (no further work required for the
  decision itself to hold).
- **Pending** — decided in principle, but implementation hasn't happened yet (see the
  ADR's own ToDo list for what's outstanding). Used in this repo for decisions that
  depend on infrastructure or tooling not built yet.
- **Superseded** — replaced by a later ADR. In this index, the replacement's number
  belongs in the **Superseded By** column (not repeated inside the Status cell), and the
  row's Title is struck through (`~~Title~~`). Inside the superseded ADR's own file,
  which has no adjacent column to defer to, its self-contained `## Status` line still
  reads `Superseded by ADR-00X` in full. Either way, the rest of the file is left
  untouched as a historical record of what was decided and why, at the time.
- **Rejected** / **Deprecated** — considered but not adopted, or adopted and later
  abandoned without a direct replacement.

## Changing a decision

These steps apply to an Accepted ADR. Edit a Proposed or Pending one directly.

1. Write a new ADR (next sequential number — numbers are never reused or renumbered).
   Its Context should explain the concrete problem that showed up with the old decision;
   its Decision is the new approach; it references the ADR it replaces.
2. Edit the old ADR's own `Status` line to `Superseded by ADR-00X`.
3. In this index: set the old ADR's Status cell to `Superseded`, fill in its
   **Superseded By** cell with a link to the new ADR, and strike through its Title.
4. Update every other doc that references the old ADR or describes its decision as
   current practice (see "Cross-referencing" below) — in the same PR as steps 1–3, not
   as a follow-up. Before merging, `grep` the repo for the old ADR's filename/number to
   find what needs updating.

## Cross-referencing from other docs

Living docs (`ai/*.md`, [`AGENTS.md`](../../AGENTS.md)) that describe *current* practice should link to the
ADR that decided it rather than re-explaining the rationale inline — one source of truth
for "why", and a short "what" in the living doc. The risk is drift: if an ADR is
superseded and the living docs that link to it aren't updated in the same change, the
repo ends up with two conflicting descriptions of "current" behavior. There's no
automated check for this yet (not worth the tooling at this repo's size); treat step 3
above as a mandatory manual check, not optional cleanup.
