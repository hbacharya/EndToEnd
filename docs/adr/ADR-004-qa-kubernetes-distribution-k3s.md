[← Back to ADR index](README.md)

# ADR-004 QA Kubernetes Distribution (k3s, Not kubeadm)

## Context

The QA cluster (`infrastructure/terraform/environments/qa`) provisions two
Hyper-V VMs - `qa-control-plane` and `qa-worker` - that need a working
Kubernetes distribution before Ansible can bootstrap ArgoCD onto them
([`docs/runbooks/qa-k3s.md`](../runbooks/qa-k3s.md)). LIVE, the other
environment this platform targets, is AWS EKS - a managed Kubernetes
service.

## Decision

Use **k3s** (not kubeadm) for the QA cluster.

## Alternatives Considered

- **kubeadm** - the standard way to hand-assemble a Kubernetes cluster:
  separately install containerd, kubelet, and kubeadm, run `kubeadm
  init`/`join`, then separately choose and install a CNI plugin, and (for
  real HA) wire up an external load balancer in front of the API servers.

  Rejected for two reasons:
  - Meaningfully heavier resource footprint and operational surface for a
    resource-constrained lab VM setup.
  - The specific skills kubeadm would teach hands-on - CNI selection/install,
    cert/etcd management, HA load-balancer wiring - are exactly the parts a
    *managed* Kubernetes service (LIVE's EKS) already abstracts away, so
    they wouldn't even transfer to where this project is headed.

  The "build a cluster from scratch" learning experience is real and
  worthwhile, but better pursued as its own separate exercise rather than
  folded into this project's actual QA environment.

## Consequences

Positive:
- Standard, CNCF-certified Kubernetes - the API, `kubectl`, and manifests
  all work the normal way, so nothing learned here is wasted (workloads,
  Helm, ArgoCD, observability all transfer).
- One binary installs everything (containerd, API server, scheduler,
  controller-manager, and a default network plugin) - much lighter on
  resources, which fits well on small lab VMs.
- Supports multi-server HA out of the box (embedded etcd, via `k3s server
  --cluster-init`) - leaves room to grow into HA later without switching
  distributions.
- Comes with sensible defaults (Traefik for ingress, ServiceLB for load
  balancing) - though this project turns both off, see
  [ADR-005](ADR-005-k3s-traefik-servicelb-disabled.md).

Negative:
- Skips the "build a cluster by hand" experience some Kubernetes courses
  use - not something this project's QA environment is trying to teach.
- Those bundled defaults (Traefik, ServiceLB) have to be explicitly turned
  off when they don't match the project's plan (see
  [ADR-005](ADR-005-k3s-traefik-servicelb-disabled.md)) - an extra step
  kubeadm wouldn't need, since kubeadm ships with nothing bundled.

## Status

Accepted
