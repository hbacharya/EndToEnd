[← Back to learning index](../README.md)

# Kubernetes concepts

A living glossary of core Kubernetes object-model concepts, added to
incrementally as this project actually uses them - not a complete
reference (see the official Kubernetes docs for that), just short,
precise notes on the pieces this project has actually touched so far.
[`k3s.md`](k3s.md), [`helm.md`](helm.md), and [`argocd.md`](argocd.md)
cover the tools that manage a cluster; this file covers the cluster's own
object model that those tools all sit on top of. Add an entry here
whenever a new concept actually comes up in a future session, rather than
front-loading the whole Kubernetes glossary now.

---

## Pod

The smallest deployable unit in Kubernetes - one or more containers that
share networking/storage and are always scheduled together onto the same
Node. Every workload eventually comes down to Pods, whether created
directly (rare) or, almost always, via a higher-level controller
(Deployment, StatefulSet, Job) that manages a set of them.

## Node

A single machine (VM or bare metal) that's part of the cluster and can run
Pods. In this project, `qa-control-plane` and `qa-worker` are both
Nodes - `kubectl get nodes` lists them, with a `Ready` status per node
meaning its kubelet is healthy and able to accept Pods.

## Namespace

A logical partition within one cluster - a way to group and isolate
resources (by team, environment, or component) without needing separate
clusters. `kube-system` (where k3s's own CoreDNS/metrics-server/
local-path-provisioner live) and `argocd` (where ArgoCD's own components
live) are both Namespaces on our single QA cluster.

## Service

A stable network identity for a set of Pods, which come and go / get
rescheduled with changing IPs. Three types matter here:
- **ClusterIP** (default) - reachable only from inside the cluster, at a
  stable internal IP.
- **NodePort** - additionally opens a fixed port on every Node's own IP,
  reachable from outside the cluster with no extra infrastructure needed.
- **LoadBalancer** - asks whatever's watching for LoadBalancer-type
  Services (normally a cloud provider) to provision a real external load
  balancer with its own IP. On bare-metal/VMs there's no cloud provider to
  do this - k3s ships its own lightweight fulfiller (ServiceLB), and
  MetalLB is the more full-featured alternative (see
  [`k3s.md`](k3s.md)).

## Ingress

A routing layer *on top of* Services - a single entry point (usually one
Service, often on ports 80/443) that fans out to many different backend
Services based on hostname/path rules, typically also terminating TLS.
Needs an Ingress *controller* actually running to do anything
(ingress-nginx, Traefik, etc.) - the `Ingress` object itself is just a
routing rule that controller reads. This project doesn't have an Ingress
controller running yet (see
[`docs/adr/ADR-005`](../../adr/ADR-005-k3s-traefik-servicelb-disabled.md)),
which is why ArgoCD's UI has no stable URL yet and needs
`kubectl port-forward` instead.

## Taint and toleration

A **taint** marks a Node as "don't schedule here unless you specifically
tolerate this" - the mechanism that keeps ordinary workload Pods off
control-plane nodes by default
(`node-role.kubernetes.io/control-plane:NoSchedule`). A **toleration** on
a Pod is the matching "I'm allowed here anyway" override. This is why, on
our one-control-plane/one-worker cluster, every actual workload (ArgoCD
included) lands on `qa-worker` - the control-plane taint isn't tolerated
by anything we've deployed.

## Job

A controller for **run-to-completion** work, unlike a Deployment/Pod,
which is meant to keep running indefinitely. A Job's Pod is expected to
finish and exit - `Succeeded` is its healthy end state, not `Running`.
This distinction caused a real bug: ArgoCD's Helm chart runs a one-shot
`argocd-redis-secret-init` Job as an install hook, and our Ansible task's
`kubectl wait --for=condition=Ready pods --all` failed on it, because a
`Succeeded` Job Pod is never going to become "Ready" again - it's supposed
to have already exited (see
[`docs/runbooks/qa-argocd.md`](../../runbooks/qa-argocd.md)'s
"Known gotchas").

## Resource requests and limits

Per-container CPU/memory declarations: a **request** is what the
scheduler reserves/guarantees when placing the Pod on a Node (affects
scheduling, not a hard cap); a **limit** is the hard ceiling the container
gets killed/throttled for exceeding. Setting these deliberately (rather
than accepting a chart's defaults) is how
`infrastructure/helm/argocd/values-qa.yaml` fits ArgoCD onto a
resource-constrained single worker Node - see
[`docs/adr/ADR-008`](../../adr/ADR-008-argocd-qa-sizing-and-disabled-components.md).

## Readiness and `kubectl wait`

A Pod's `Ready` condition means its containers have started *and* passed
any configured readiness checks - not just "the process is running."
`kubectl wait --for=condition=Ready ...` blocks until that's true (or
times out), which is why Ansible tasks use it instead of a fixed `sleep`
guess. Combine with a `--field-selector` when waiting across many Pods at
once, to exclude ones (like completed Jobs, above) that were never going
to satisfy the condition in the first place.
