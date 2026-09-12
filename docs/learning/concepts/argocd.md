[← Back to learning index](../README.md)

# ArgoCD concepts

Notes from bootstrapping ArgoCD onto the QA cluster (session 003) - see
[`docs/runbooks/qa-argocd.md`](../../runbooks/qa-argocd.md)
for the operational how-to, and
[`docs/adr/ADR-006`](../../adr/ADR-006-ansible-control-node-and-helm-kubectl-placement.md) /
[`ADR-008`](../../adr/ADR-008-argocd-qa-sizing-and-disabled-components.md)
for the decisions behind how it's installed and sized.

---

## GitOps, in one sentence

Instead of a CI pipeline *pushing* changes into a cluster (`kubectl apply`
as a deploy step), a GitOps controller running *inside* the cluster
continuously *pulls* from a Git repository and reconciles the cluster to
match what it finds there - drift gets corrected automatically, not just
at deploy time, and "what's actually running" is always answerable by
"whatever the repo currently says," not by trusting that some past deploy
job actually succeeded. ArgoCD is that controller.

## Application and Project

An **Application** is ArgoCD's core custom resource: it declares a source
(a Git repo + path + revision, or a Helm chart) and a destination (a
cluster + namespace), and ArgoCD continuously compares the two. A
**Project** is a grouping/RBAC boundary over a set of Applications - which
repos/clusters/namespaces its Applications are allowed to target, and who
can do what to them. Neither exists yet in this project
(`infrastructure/argocd/{applications,projects}` is still an empty folder
per the Folder Map) - there's nothing to declare an Application *for*
until the actual apps are containerized, a later phase.

## Sync

**Sync** is the reconcile action - compare desired (Git) state to live
(cluster) state, and apply whatever's different. Can be automatic (ArgoCD
syncs the moment it detects drift) or manual (someone clicks/triggers it) -
a policy choice per Application, not a global setting. "OutOfSync" is
ArgoCD's status for "Git and the cluster currently disagree," not
necessarily an error - it's just the normal state between a Git change and
the next reconcile.

## The bootstrapping paradox

ArgoCD is supposed to own every workload's deployment - but something has
to deploy *ArgoCD itself* first, since it obviously can't manage its own
installation before it exists. This is why Ansible installs it directly
via Helm
([`ADR-006`](../../adr/ADR-006-ansible-control-node-and-helm-kubectl-placement.md))
rather than through an Application manifest: a one-time, deliberate
exception to the "ArgoCD owns everything" rule, not a loophole in it. Once
ArgoCD exists, everything else (ingress-nginx, cert-manager, Kafka, Redis,
OpenSearch, the three apps) genuinely does go through it as Applications -
only ArgoCD's own existence is bootstrapped a different way.

## App of Apps

A pattern (not yet used in this project, but relevant to the still-empty
`infrastructure/argocd/applications/` folder) where one root Application's
source is itself a directory of *other* Application manifests - syncing
the root Application creates/updates all the child Applications it points
at. Useful for bootstrapping many workloads from a single entry point
rather than manually creating each Application by hand; likely how this
project will structure `infrastructure/argocd/applications/` once there's
more than one or two things for ArgoCD to manage.

## Initial access: no ingress yet

ArgoCD serves its own UI/API over HTTPS with a self-generated, self-signed
certificate out of the box - nothing to configure for that part. What *is*
missing right now is a stable way to reach it: no ingress controller
exists yet (ingress-nginx is itself an ArgoCD-managed workload, so it
can't already be running to expose ArgoCD's own UI - the same
bootstrapping paradox as above, one level up the stack). Initial access is
`kubectl port-forward`, the standard ArgoCD getting-started pattern for
exactly this situation.

## Mapped onto this project

- `infrastructure/ansible/roles/argocd_bootstrap/tasks/main.yml` - the
  Helm-based install.
- `infrastructure/helm/argocd/values-qa.yaml` - QA sizing,
  `dex`/`notifications` disabled
  ([`ADR-008`](../../adr/ADR-008-argocd-qa-sizing-and-disabled-components.md)).
- `infrastructure/argocd/{applications,projects}` - still empty; where
  actual `Application`/`Project` manifests will live once there's
  something to sync.
- [`docs/adr/ADR-002-deployment-promotion-via-gitops-repo.md`](../../adr/ADR-002-deployment-promotion-via-gitops-repo.md) -
  a related, still-`Pending` decision about *where* the Application
  manifests ArgoCD watches will eventually live (a separate `todo-gitops`
  repo, not this one).
