[← Back to ADR index](README.md)

# ADR-006 Ansible Control Node and Helm/kubectl Placement

## Context

- Ansible doesn't run natively on Windows, so bootstrapping the QA
  cluster needed a Linux environment to drive it from.
- WSL2 was already present on the laptop, but only as Docker Desktop's
  own internal, minimal utility distro - not a general-purpose
  environment suitable for this.
- The ArgoCD bootstrap role also needed `helm` and `kubectl` to run
  somewhere with access to the cluster's API - raising the same "where
  does this tooling actually execute" question a second time, for a
  different pair of tools.
- This is QA-specific: Ansible is not used for LIVE at all - EKS manages
  its own nodes, and ArgoCD there is bootstrapped by Terraform instead.

## Decision

- Install a dedicated **Ubuntu 24.04 LTS distro on WSL2** as the Ansible
  control node.
- Install `helm` on **`qa-control-plane` itself**, driven by Ansible
  over SSH, rather than on the WSL2 control node.
- Invoke `kubectl` on **`qa-control-plane` itself** too, where it's
  already available from the k3s install, rather than on the WSL2
  control node.

## Alternatives Considered

Control node:

- **Debian on WSL2 instead of Ubuntu** - rejected: Ubuntu matches the
  cluster VMs, so skills transfer, and has more beginner-friendly
  tutorials. The small resource difference wasn't worth giving that up.
- **Running Ansible in a Docker container** - rejected: more setup on
  every run, since the repo and SSH keys need mounting into a fresh
  container each time.
- **Running Ansible from `qa-control-plane` itself** - rejected: a VM
  rebuild would take Ansible down with it, and it's not how Ansible is
  normally used - the control node should sit outside what it manages.

Cluster-admin tooling placement:

- **`helm` on the WSL2 control node** - rejected: would need a working
  kubeconfig and a verified network path from WSL2 to the cluster's API
  server. Running it on `qa-control-plane` avoids both.
- **`kubectl` on the WSL2 control node** - rejected: `kubectl` already
  comes bundled with k3s on `qa-control-plane`, so nothing extra to
  install there. Using it from WSL2 would mean installing a standalone
  copy, plus the same kubeconfig/network requirements as above.

## Consequences

Positive:
- The control node survives a VM rebuild (`terraform destroy`/`apply`),
  since it lives outside the cluster entirely.
- Command and troubleshooting experience matches the real cluster nodes
  (same Ubuntu 24.04).
- No kubeconfig-copying step, and no dependency on WSL2's network path to
  the cluster ever needing to work.

Negative:
- The WSL2 distro is another environment on the laptop, separate from
  the cluster VMs.

## Status

Accepted
