# ADR-006 Ansible Control Node and Cluster-Admin Tooling Placement

## Context

Ansible doesn't run natively on Windows, so bootstrapping the QA cluster
(session 003) needed a Linux environment to drive it from. WSL2 was
already present on the laptop (from Phase 1's `qemu-img` work), but only
as Docker Desktop's own internal, minimal utility distro - not a
general-purpose environment suitable for this. Separately, the ArgoCD
bootstrap role ([`docs/runbooks/qa-argocd.md`](../runbooks/qa-argocd.md)) needed `helm` and
`kubectl` to run somewhere with access to the cluster's API - which raised
the same "where does this tooling actually execute" question a second
time, for a different pair of tools.

This is QA-specific: per
[`ai/deployment-standards.md`](../../ai/deployment-standards.md#tooling-boundaries)'s
"Tooling Boundaries" section, Ansible is not used for LIVE at all - EKS
manages its own nodes, and ArgoCD there is bootstrapped by Terraform
instead. Nothing here applies to LIVE.

## Decision

Install a dedicated **Ubuntu 24.04 LTS distro on WSL2** as the Ansible
control node. Cluster-admin tools (`helm`, `kubectl`) are installed and
invoked on **`qa-control-plane` itself**, driven by Ansible over SSH,
rather than on the WSL2 control node.

## Alternatives Considered

- **Debian on WSL2 instead of Ubuntu** - rejected: Ubuntu matches the OS
  actually running on the cluster VMs (troubleshooting commands and
  behavior transfer directly) and has far more beginner-facing tutorials
  available. The resource-footprint difference between the two (a few
  hundred MB of disk, one extra idle background daemon on Ubuntu) was
  checked and found too small to outweigh either benefit.
- **Running Ansible via a Docker container** instead of a dedicated WSL2
  distro - rejected: adds real per-run ceremony (mounting the repo and SSH
  keys into a fresh container on every invocation) to save a disk footprint
  that turned out smaller than initially assumed once WSL2 distro sizing
  was actually checked, rather than estimated.
- **Running Ansible from `qa-control-plane` itself** - rejected: couples
  the automation tool to a cluster node that might get rebuilt (losing
  Ansible along with it), and is not how Ansible is conventionally used -
  the control node is normally external to everything it manages.
- **Installing `helm`/`kubectl` on the WSL2 control node** instead of on
  `qa-control-plane` - rejected: would require a working kubeconfig and a
  verified network path from WSL2 to the cluster's API server on the
  laptop's LAN. Placing them on the cluster's own control-plane node
  instead avoids both, and doesn't reintroduce the "tooling lost on
  rebuild" problem the Ansible placement decision above was avoiding -
  `helm`/`kubectl` are just CLI clients, re-installed idempotently by the
  same Ansible role every run, not a standing dependency.

## Consequences

Positive:
- The control node survives a VM rebuild (`terraform destroy`/`apply`),
  since it lives outside the cluster entirely.
- Command and troubleshooting experience matches the real cluster nodes
  (same Ubuntu 24.04).
- No kubeconfig-copying step, and no dependency on WSL2's network path to
  the cluster ever needing to work.

Negative:
- The WSL2 distro is another environment on the laptop to keep up to date
  (disk space, occasional `apt upgrade`) - tracked under
  [`docs/roadmap/backlog.md`](../roadmap/backlog.md)'s "Dependency & version currency" section.
- `helm`/`kubectl` commands run over SSH rather than locally from the
  control node, so every ArgoCD-related Ansible task needs `become: true`
  and a working SSH connection to `qa-control-plane` - no local fallback if
  that connection is down.

## Status

Accepted
