[← Back to runbook index](README.md)

# Runbook: QA ArgoCD Bootstrap via Ansible

Installs ArgoCD onto the already-running k3s cluster, and seeds its
App-of-Apps root `Application` in the same run. Config lives in
`infrastructure/ansible/roles/{argocd_bootstrap,argocd_apps_bootstrap}` and
`infrastructure/helm/argocd/values-qa.yaml`.

Installing ArgoCD itself and seeding its root `Application` are the only
two things Ansible does directly rather than leaving to ArgoCD - a
bootstrapping exception, not a change to the rule. Per
[`ai/deployment-standards.md`](../../ai/deployment-standards.md), once
ArgoCD is watching the root `Application` (this playbook's last step) it
owns every other workload (ingress-nginx, cert-manager, MetalLB, and later
Kafka, Redis, OpenSearch, the three apps) via ordinary GitOps sync - see
[`qa-platform-ingress.md`](qa-platform-ingress.md).

**Scope: QA only.** This runbook installs ArgoCD *onto the QA k3s cluster*
via Ansible + Helm. LIVE (AWS EKS) also runs ArgoCD, but Terraform bootstraps
it there instead of Ansible - see
[`ai/deployment-standards.md`](../../ai/deployment-standards.md#tooling-boundaries)'s
"Tooling Boundaries" section. Once ArgoCD exists on either environment, it
takes over identically from there (workload sync via Helm/GitOps).

## Prerequisites

- The k3s cluster from [`qa-k3s.md`](qa-k3s.md), already up and `Ready` on
  both nodes.
- The Ansible control node from [`qa-ansible.md`](qa-ansible.md), set up
  and with the SSH agent unlocked for the session.

## Standard workflow

```bash
wsl -d Ubuntu-24.04
export SSH_AUTH_SOCK=~/.ssh/agent.sock
cd /mnt/c/Hardik/Learn/EndToEnd/infrastructure/ansible

ansible-playbook argocd-bootstrap.yml   # idempotent, safe to re-run
```

## What the playbook does

Runs entirely on `qa-control-plane` (via Ansible over SSH, not from the
WSL2 control node - see "Design decisions"):

1. Installs `helm` (official `get-helm-3` script) if not already present.
2. Adds the official `argo` Helm repository and updates it.
3. Copies `infrastructure/helm/argocd/values-qa.yaml` onto the node.
4. `helm upgrade --install argocd argo/argo-cd --namespace argocd
   --create-namespace -f <values>` - installs or updates ArgoCD.
5. Waits for all ArgoCD pods to report `Ready`.
6. Copies `infrastructure/argocd/root-app.yaml` onto the node and applies
   it (`kubectl apply -f`) - see
   [`qa-platform-ingress.md`](qa-platform-ingress.md) for what ArgoCD does
   from there. Safe to run in the same pass as steps 1-5: step 5 already
   confirms ArgoCD's pods are `Ready` before this step runs.

## Design decisions

Where `helm`/`kubectl` execute, and ArgoCD's QA-specific resource sizing
and disabled components, are now ADRs rather than here:

- [`docs/adr/ADR-006-ansible-control-node-and-helm-kubectl-placement.md`](../adr/ADR-006-ansible-control-node-and-helm-kubectl-placement.md) -
  `helm`/`kubectl` run on `qa-control-plane` itself, not the WSL2 control
  node.
- [`docs/adr/ADR-008-argocd-qa-sizing-and-disabled-components.md`](../adr/ADR-008-argocd-qa-sizing-and-disabled-components.md) - QA
  resource values, Dex/notifications disabled.

One thing worth noting, since it was a consequence of timing rather than
an independent decision: **the App-of-Apps root `Application` (step 6
above) is what eventually gives ArgoCD's UI a real ingress route**, but
only once ArgoCD has synced ingress-nginx and cert-manager in - which
can't happen instantly, since those are themselves ArgoCD-managed
workloads pulled in *through* the root `Application` this same playbook
run just applied. Until that sync completes, `kubectl port-forward` (below)
remains the way in. See [`qa-platform-ingress.md`](qa-platform-ingress.md)
for the full sync sequence and how `https://argocd-qa.local` comes up.

`argocd-server` keeps serving its own internal self-signed TLS unchanged
throughout - the ingress in `qa-platform-ingress.md` bolts on as a
separate `Application` rather than modifying `values-qa.yaml`, so
`kubectl port-forward` below stays valid exactly as written, before *and*
after ingress-nginx exists.

## Verifying it worked / logging in

```bash
ssh ubuntu@192.168.1.201
kubectl -n argocd get pods
```
All five pods (`argocd-application-controller`, `argocd-applicationset-controller`,
`argocd-redis`, `argocd-repo-server`, `argocd-server`) should show `1/1 Running`.
(Plain `kubectl`, no `sudo`/`k3s` prefix needed - see
[`docs/cheatsheets/kubernetes-commands.md`](../cheatsheets/kubernetes-commands.md).)

Get the initial admin password (one-time; ArgoCD prompts you to change it
on first login, and this secret is deleted once you do):
```bash
kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
```

Then, in that same SSH session, port-forward the UI onto the VM's own LAN
IP so it's reachable from Windows directly (no SSH tunnel needed, since
`qa-control-plane` is already on the LAN):
```bash
kubectl port-forward --address 0.0.0.0 svc/argocd-server -n argocd 8080:443
```
Leave that running, then browse to `https://192.168.1.201:8080` from
Windows - accept the self-signed certificate warning (ArgoCD serves its own
self-signed cert out of the box; this is expected until a real cert-manager
`ClusterIssuer` is wired up later) and log in as `admin` with the password
above.

## Known gotchas hit while building this

- **`kubectl wait --for=condition=Ready pods --all` fails on completed
  Helm hook Jobs.** ArgoCD's chart runs a one-shot `argocd-redis-secret-init`
  Job pod that finishes and exits - it's never going to satisfy "Ready"
  (it's not still running), so a blanket `pods --all` wait fails even when
  every real, long-running pod is healthy. Fixed by adding
  `--field-selector=status.phase!=Succeeded` to exclude already-completed
  pods from the wait. (See
  [`docs/learning/concepts/kubernetes.md`](../learning/concepts/kubernetes.md)'s
  "Job" entry for the general concept.)
- **Claude Code's auto-mode safety classifier blocked the command that
  retrieves and decodes the ArgoCD initial admin password**, even though
  it's the standard, documented way to get your own password for your own
  lab cluster - decoding a Kubernetes Secret and printing it looks similar
  to a credential-exfiltration pattern to an automated classifier. Worth
  knowing if reproducing this with an AI coding tool: that step may need to
  be run manually rather than by the assistant, regardless of which tool
  you use.

## Not yet done

This playbook applies the App-of-Apps root `Application` (step 6 above),
but doesn't wait for or verify what ArgoCD does with it. See
[`qa-platform-ingress.md`](qa-platform-ingress.md) for that: watching
MetalLB/cert-manager/ingress-nginx/ArgoCD's own ingress actually sync in,
and the manual hosts-file/CA-import steps.
