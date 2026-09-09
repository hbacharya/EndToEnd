# ADR-004 QA Kubernetes Distribution (k3s, Not kubeadm)

## Context

The QA cluster (`infrastructure/terraform/environments/qa`) provisions two
Hyper-V VMs - `qa-control-plane` (2 vCPU/3GB) and `qa-worker` (2 vCPU/6GB),
per session 001 - that need a working Kubernetes distribution before
Ansible can bootstrap ArgoCD onto them
([`docs/runbooks/qa-k3s.md`](../runbooks/qa-k3s.md)). The choice was deliberately deferred
from session 001 to session 003 to confirm properly, rather than default
to what [`docs/roadmap/devops-setup-ideas.md`](../roadmap/devops-setup-ideas.md)'s earlier, rough notes
sketched (that doc leaned kubeadm, written before this decision was
solid). LIVE, the other environment this platform targets, is AWS
EKS - a managed Kubernetes service.

## Decision

Use **k3s** (not kubeadm) for the QA cluster.

## Alternatives Considered

- **kubeadm** - the standard way to hand-assemble a Kubernetes cluster:
  separately install containerd, kubelet, and kubeadm, run `kubeadm
  init`/`join`, then separately choose and install a CNI plugin, and (for
  real HA) wire up an external load balancer in front of the API servers.
  Rejected for two reasons: (a) meaningfully heavier resource footprint and
  operational surface for a lab running on VMs sized 3GB/6GB; (b) the
  specific skills kubeadm would teach hands-on - CNI selection/install,
  cert/etcd management, HA load-balancer wiring - are exactly the parts a
  *managed* Kubernetes service (LIVE's EKS) already abstracts away, so they
  wouldn't even transfer to where this project is headed. The "build a
  cluster from scratch" learning experience is real and worthwhile, but
  better pursued as its own separate exercise rather than folded into this
  project's actual QA environment.

## Consequences

Positive:
- CNCF-certified, standard Kubernetes API/`kubectl`/manifests - no
  learning-transfer loss for anything actually relevant to this project
  (workloads, Helm, ArgoCD, observability).
- Single-binary install bundling containerd, the API server, scheduler,
  controller-manager, and a default CNI - substantially lower resource
  overhead, fitting the 3GB/6GB VM sizing.
- Native multi-server HA via embedded etcd (`k3s server --cluster-init`
  plus joining more servers) - supports a future HA growth path without
  re-platforming later.
- Ships bundled defaults (Traefik ingress, ServiceLB) that fulfill common
  needs out of the box - though this project replaces both, see [ADR-005](ADR-005-k3s-traefik-servicelb-disabled.md).

Negative:
- Diverges from the "hand-assembled cluster" experience some Kubernetes
  learning material assumes; deliberately not pursuing that experience on
  this project's QA environment.
- k3s's bundled defaults need explicit attention/overrides when the
  project's actual plan differs from them (see [ADR-005](ADR-005-k3s-traefik-servicelb-disabled.md)) - an extra "know
  what to disable" step kubeadm wouldn't have, since kubeadm starts with
  nothing bundled.

## Status

Accepted
