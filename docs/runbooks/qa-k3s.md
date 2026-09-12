[← Back to runbook index](README.md)

# Runbook: QA k3s Cluster via Ansible

Bootstraps k3s on the two Hyper-V VMs Terraform provisions (`qa-control-plane`,
`qa-worker`) and joins them into a cluster. Config lives in
`infrastructure/ansible`.

This runbook covers k3s only - it does not bootstrap ArgoCD (see
[`qa-argocd.md`](qa-argocd.md)), and it assumes the Ansible control node is
already set up (see [`qa-ansible.md`](qa-ansible.md) - do that first).

**Scope: QA only.** LIVE (AWS EKS) never runs k3s at all - EKS manages its
own nodes, and ArgoCD there gets bootstrapped by Terraform instead. See
[`ai/deployment-standards.md`](../../ai/deployment-standards.md#tooling-boundaries)'s
"Tooling Boundaries" section.

## Prerequisites

- The Ansible control node from [`qa-ansible.md`](qa-ansible.md), set up
  and with the SSH agent unlocked for the session.

## Standard workflow

```bash
wsl -d Ubuntu-24.04
export SSH_AUTH_SOCK=~/.ssh/agent.sock
cd /mnt/c/Hardik/Learn/EndToEnd/infrastructure/ansible

ansible-playbook k3s-cluster.yml    # full run - idempotent, safe to re-run
```

## What the playbook does

1. **`common` role** (both nodes): apt update/upgrade, installs
   `curl`/`ca-certificates`, installs and enables `chrony` for time sync.
2. **`k3s_server` role** (control-plane only): installs k3s in server mode
   via the official install script with `--disable traefik --disable
   servicelb` (see "Design decisions"), waits for the node to report
   `Ready`, captures the join token from `/var/lib/rancher/k3s/server/node-token`.
3. **`k3s_agent` role** (worker only): installs k3s in agent mode, joining
   the control-plane using the captured token.

## Design decisions

- [`docs/adr/ADR-004-qa-kubernetes-distribution-k3s.md`](../adr/ADR-004-qa-kubernetes-distribution-k3s.md) - k3s over kubeadm.
- [`docs/adr/ADR-005-k3s-traefik-servicelb-disabled.md`](../adr/ADR-005-k3s-traefik-servicelb-disabled.md) - disabling
  Traefik and ServiceLB.

## Verifying it worked

```bash
ssh ubuntu@192.168.1.201 'kubectl get nodes -o wide'
```
Both `qa-control-plane` and `qa-worker` should show `Ready`. (Plain
`kubectl`, no `sudo`/`k3s` prefix needed - see
[`docs/cheatsheets/kubernetes-commands.md`](../cheatsheets/kubernetes-commands.md)
for why.)

```bash
ssh ubuntu@192.168.1.201 'kubectl get pods -A'
```
Only `coredns`, `local-path-provisioner`, and `metrics-server` should be
running in `kube-system` - no `traefik`, no `svclb-*` pods (confirms the
disable flags took effect).

## Known gotchas hit while building this

- **`kubectl wait --for=condition=Ready node/<name>` instead of a
  hand-rolled jsonpath + retry loop.** The first version of this step used
  `command: k3s kubectl get node ... -o jsonpath={...=='Ready'...}` inside a
  retry loop - Ansible's `command` module strips quote characters during
  its own argument tokenization (see
  [`qa-ansible.md`](qa-ansible.md)'s "Known gotchas" for the general
  lesson), which silently broke the jsonpath filter. `kubectl wait` is a
  built-in primitive for exactly this, with no quoting to get wrong.

## Not yet done

- **MetalLB** - deliberately deferred as its own future learning session;
  ServiceLB is disabled with no replacement in place yet.

ArgoCD bootstrap is done - see [`qa-argocd.md`](qa-argocd.md).
