# Architecture Decision Records

This folder records significant architecture/process decisions and the reasoning behind
them. Once written, an ADR's Context/Decision/Consequences are never edited to reflect a
later change of mind — only its `Status` line changes. If a decision needs to change,
write a new ADR instead of rewriting an old one; the old one stays as history.

## Index

| ADR | Title | Status |
| --- | --- | --- |
| [ADR-001](ADR-001-repository-and-branching-strategy.md) | Repository and Branching Strategy | Accepted |
| [ADR-002](ADR-002-qa-golden-image-source.md) | QA Golden Image Source | Accepted |
| [ADR-003](ADR-003-deployment-promotion-via-gitops-repo.md) | Deployment Promotion via a Separate GitOps Repository | Pending |
| [ADR-004](ADR-004-qa-kubernetes-distribution-k3s.md) | QA Kubernetes Distribution (k3s, Not kubeadm) | Accepted |
| [ADR-005](ADR-005-k3s-traefik-servicelb-disabled.md) | Disable k3s's Bundled Traefik and ServiceLB | Accepted |
| [ADR-006](ADR-006-ansible-control-node-and-tooling-placement.md) | Ansible Control Node and Cluster-Admin Tooling Placement | Accepted |
| [ADR-007](ADR-007-ansible-ssh-auth-via-agent.md) | SSH Authentication for Ansible (ssh-agent, Reusing the Existing Key) | Accepted |
| [ADR-008](ADR-008-argocd-qa-sizing-and-disabled-components.md) | ArgoCD QA Resource Sizing and Disabled Components | Accepted |
| [ADR-009](ADR-009-ingress-nginx-exposure-via-metallb.md) | Expose ingress-nginx via MetalLB, Not NodePort | Accepted |
| [ADR-010](ADR-010-argocd-app-of-apps-structure.md) | ArgoCD App-of-Apps Structure | Accepted |
| [ADR-011](ADR-011-argocd-private-repo-access-via-deploy-key.md) | ArgoCD Private Repo Access via SSH Deploy Key | Accepted |

Add a row here whenever a new ADR is added, and update the Status column whenever an
ADR's status changes (e.g. to `Superseded by ADR-00X`) — in the same change, not as a
follow-up.

## Status values

- **Proposed** — under discussion, not yet decided.
- **Accepted** — decided, and actionable/true now (no further work required for the
  decision itself to hold).
- **Pending** — decided in principle, but implementation hasn't happened yet (see the
  ADR's own ToDo list for what's outstanding). Used in this repo for decisions that
  depend on infrastructure or tooling not built yet.
- **Superseded by ADR-00X** — replaced by a later ADR. The rest of the file is left
  untouched as a historical record of what was decided and why, at the time.
- **Rejected** / **Deprecated** — considered but not adopted, or adopted and later
  abandoned without a direct replacement.

## Changing a decision

1. Write a new ADR (next sequential number — numbers are never reused or renumbered).
   Its Context should explain the concrete problem that showed up with the old decision;
   its Decision is the new approach; it references the ADR it replaces.
2. Edit the old ADR's `Status` line only, to `Superseded by ADR-00X`.
3. Update every other doc that references the old ADR or describes its decision as
   current practice (see "Cross-referencing" below) — in the same PR as step 1–2, not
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
