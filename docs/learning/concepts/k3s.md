[← Back to learning index](../README.md)

# k3s concepts

Notes from bootstrapping the QA cluster (session 003) - see
[`docs/runbooks/qa-k3s.md`](../../runbooks/qa-k3s.md) for
the operational how-to, and
[`docs/adr/ADR-004`](../../adr/ADR-004-qa-kubernetes-distribution-k3s.md)
(k3s over kubeadm) /
[`ADR-005`](../../adr/ADR-005-k3s-traefik-servicelb-disabled.md) (disabling
Traefik/ServiceLB) for why the decisions below were actually made, not
just what they are.

---

## What k3s actually is

A single, small binary that bundles everything a Kubernetes cluster needs
into one process: the API server, scheduler, controller-manager, a
container runtime (`containerd`), a default CNI (flannel), and a handful
of optional bundled add-ons (Traefik ingress, "ServiceLB," a `local-path`
storage provisioner, `metrics-server`). It's still a fully CNCF-certified,
conformant Kubernetes distribution - the same `kubectl`, the same API, the
same manifests as any other cluster; the bundling is purely about how it's
*installed and run*, not a different or reduced API surface.

Contrast with **kubeadm**, the standard "vanilla" way to hand-assemble a
cluster: separately install `containerd`, `kubelet`, and `kubeadm`, run
`kubeadm init`/`join`, then separately choose and install a CNI plugin -
nothing bundled at all. More moving parts and more to operate, but a
closer look at how a cluster's individual pieces actually fit together.
Neither is "more Kubernetes" than the other; it's a tradeoff between
operational simplicity and hands-on visibility into the bootstrap
plumbing.

## `server` and `agent`, not "control-plane" and "worker"

k3s's own vocabulary for the two node roles is **server** (runs the
control-plane components) and **agent** (runs just kubelet + containerd,
joins an existing server). Worth knowing distinctly from the generic
Kubernetes terms "control-plane" and "worker" - our actual VM *hostnames*
use the generic terms (`qa-control-plane`, `qa-worker`), but the install
flags/env vars you actually type are `k3s server` / `k3s agent`.

## How a node joins - the token

A k3s server generates a **node token** on first start
(`/var/lib/rancher/k3s/server/node-token`) and serves its API on `:6443`.
An agent joins by calling the install script with that token and the
server's URL:
```bash
curl -sfL https://get.k3s.io | K3S_URL=https://<server-ip>:6443 K3S_TOKEN=<token> sh -s - agent
```
This is the direct equivalent of `kubeadm join`'s token-based bootstrap -
the same underlying idea (a shared secret authorizes the new node to
register), just packaged as one script instead of `kubeadm token create` +
`kubeadm join` as two separate steps.

## The datastore: SQLite by default, embedded etcd for HA

A single k3s server defaults to an embedded SQLite database for cluster
state - lighter than etcd, but not distributed, so it can't survive that
one server going down. Real multi-server HA needs `k3s server
--cluster-init` on the first server (switches to an **embedded etcd**
cluster) and joining additional servers the same way agents join, just in
server mode. This is why k3s can grow into genuine HA without
re-platforming to kubeadm later - the growth path is built in, just not
exercised yet in this project's single-server QA setup.

## Bundled defaults, and why some are disabled here

k3s auto-enables several components on first server start:
- **Traefik** (ingress controller)
- **ServiceLB** (fulfills `type: LoadBalancer` Services by binding the
  requested port directly on a node - k3s's answer to bare-metal having no
  cloud LB to provision one automatically)
- **local-path-provisioner** (dynamic PersistentVolume provisioning from
  local node disk)
- **metrics-server** (CPU/memory metrics for `kubectl top` and
  autoscaling)

This project disables the first two
(`--disable traefik --disable servicelb`) because the plan is
ArgoCD-managed **ingress-nginx** and (eventually) **MetalLB** instead -
running both pairs at once would fight over the same ports/Service type.
See [`ADR-005`](../../adr/ADR-005-k3s-traefik-servicelb-disabled.md) for
the full reasoning. The other two (`local-path-provisioner`,
`metrics-server`) are left enabled - nothing in this project's plan
replaces them.

## Where things live on disk

- `/etc/rancher/k3s/k3s.yaml` - the kubeconfig, generated on server start.
  Defaults to strict permissions; we install with
  `--write-kubeconfig-mode 644` so any local user can read it without
  `sudo`, since this is a single-user lab, not a shared multi-tenant box.
- `/usr/local/bin/k3s` - the single binary; `kubectl`, `crictl`, `ctr` are
  usually symlinked to it too if not already present.
- `k3s kubectl ...` always works regardless of symlink state - it invokes
  the bundled implementation directly, which is why our Ansible tasks use
  that form rather than bare `kubectl`.

## Mapped onto this project

- `infrastructure/ansible/roles/k3s_server/tasks/main.yml` - installs in
  server mode, waits for `Ready`, captures the join token.
- `infrastructure/ansible/roles/k3s_agent/tasks/main.yml` - installs in
  agent mode using that token.
- [`docs/adr/ADR-004-qa-kubernetes-distribution-k3s.md`](../../adr/ADR-004-qa-kubernetes-distribution-k3s.md) -
  why k3s, not kubeadm.
- [`docs/adr/ADR-005-k3s-traefik-servicelb-disabled.md`](../../adr/ADR-005-k3s-traefik-servicelb-disabled.md) -
  why Traefik/ServiceLB are off.
