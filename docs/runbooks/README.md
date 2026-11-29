[← Back to docs index](../../README.md)

# Runbooks

A runbook is the step-by-step "how to actually run this" doc for one piece
of infrastructure - prerequisites, the standard workflow, and verification
steps. It answers *how*, not *why* - see "Relationship to other docs" below
for where the reasoning behind each step, and troubleshooting for problems
already hit, actually live.

## Index

Split by environment, since QA and LIVE use different tooling end-to-end
(see [`ai/deployment-standards.md`](../../ai/deployment-standards.md#tooling-boundaries)'s
"Tooling Boundaries") - a QA runbook's steps never apply to LIVE, or vice
versa.

### QA

| # | Runbook | Covers |
| --- | --- | --- |
| 1 | [QA Hyper-V VMs via Terraform](qa-terraform.md) | Provisioning `qa-control-plane` and `qa-worker` |
| 2 | [QA Ansible Control Node Setup](qa-ansible.md) | The shared prerequisite for every QA Ansible playbook - WSL2, SSH key, `ssh-agent` |
| 3 | [QA k3s Cluster via Ansible](qa-k3s.md) | Bootstrapping k3s onto those VMs |
| 4 | [QA ArgoCD Bootstrap via Ansible](qa-argocd.md) | Installing ArgoCD onto the cluster |
| 5 | [QA Platform Ingress](qa-platform-ingress.md) | App-of-Apps root, MetalLB, cert-manager, ingress-nginx, ArgoCD's own UI ingress |
| 6 | [QA Todo Apps](qa-apps.md) | Credentials, first deployment, verification and rollback of `todo-api` and `todo-ui` |
| 7 | [QA Teardown](qa-teardown.md) | Destroying the whole QA environment (both VMs and everything on them) |

### LIVE

| # | Runbook | Covers |
| --- | --- | --- |
| _none yet_ | | |

LIVE is temporary/on-demand, provisioned only when actually needed (see
[`ai/deployment-standards.md`](../../ai/deployment-standards.md#environments)'s
"Environments" section) - its Terraform-based EKS provisioning and
Terraform-bootstrapped ArgoCD (not Ansible - LIVE never uses Ansible at
all) will each get their own runbook once that work actually starts.

Add a row to the relevant table whenever a new runbook is added, in the
same change - and feel free to renumber a table's `#` column if a new
runbook logically belongs in the middle rather than at the end (safe to do;
see "Numbering" below for why).

## Numbering

Filenames are plain kebab-case slugs with **no numeric prefix**
(`short-kebab-case-slug.md`) - a runbook is referenced everywhere else in
the repo (ADRs, session notes, other runbooks) by that descriptive name,
never by a number. The sequence lives only in each table's `#` column
above.

This is deliberately different from `docs/adr/`'s and `docs/sessions/`'s
conventions, where the number *is* part of the filename
(`ADR-NNN-slug.md` / `NNN-slug.md`) and is therefore never reused or
renumbered - renumbering there would silently break every cross-reference
to that file elsewhere in the repo. Runbooks don't have that problem in the
first place, since nothing outside this index depends on a runbook's
position number: reordering the `#` column here is a pure documentation
edit, safe to do freely whenever a new runbook actually belongs in the
middle of the sequence.

## Relationship to other docs

- **ADRs** ([`docs/adr/`](../adr/)) hold the *why* - the decision, alternatives
  considered, and consequences behind a choice made while building a
  runbook's procedure. A runbook links to the relevant ADR rather than
  re-explaining the reasoning inline.
- **Session notes** ([`docs/sessions/`](../sessions/)) hold the *journey* - the
  back-and-forth, dead ends, and retrospective from the session a runbook
  (or ADR) came out of.
- **[`docs/learning/concepts/`](../learning/concepts/)** holds background/conceptual explanations
  (what is Terraform, how does cloud-init work) that a runbook assumes
  and links to rather than re-teaches.
- **[`docs/troubleshooting/`](../troubleshooting/README.md)** holds symptom-first
  write-ups of problems actually hit - a runbook doesn't need to carry its
  own "known gotchas" list; link there instead.

A runbook itself should stay lean: setup steps, the commands to run, and
how to verify it worked - not decision rationale, narrative, or
troubleshooting write-ups, all of which drift out of sync if duplicated in
two places.
