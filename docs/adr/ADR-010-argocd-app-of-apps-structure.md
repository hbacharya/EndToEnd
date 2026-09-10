# ADR-010 ArgoCD App-of-Apps Structure

## Context

`ai/deployment-standards.md` already establishes that ArgoCD owns every
workload after bootstrap, via an App-of-apps pattern. Three concrete
questions had to be settled to actually build that, none of which the
standards doc answers: how the root `Application` itself gets created in
the first place (ArgoCD can't sync a manifest it doesn't know exists yet),
how `infrastructure/argocd/applications/` should be organized as more
workloads (Kafka, Redis, OpenSearch, the three `todo-*` apps) get added,
and whether those workloads need custom ArgoCD `AppProject`s now or can
use the built-in `default` project.

## Decision

**Bootstrap:** `infrastructure/argocd/root-app.yaml` is applied exactly
once, directly via `kubectl apply` (automated by the `argocd_apps_bootstrap`
role, run as the second role in `infrastructure/ansible/argocd-bootstrap.yml`
immediately after the `argocd_bootstrap` role installs ArgoCD itself - one
playbook run covers both, since ArgoCD's pods are already confirmed
`Ready` by the time the first role finishes, so there's no reason to make
this a second, separate invocation). This is the same kind of exception
ArgoCD's own installation already is
([ADR-006](ADR-006-ansible-control-node-and-tooling-placement.md)):
something has to exist outside GitOps to seed GitOps in the first place.
After this one bootstrap run, the root `Application` manages itself (it
recurses into the same repo path it lives outside of) and every other
`Application`/CR beneath it, with no further manual `kubectl apply` ever
needed again.

**Layout:** `infrastructure/argocd/applications/` is split into
`platform/` (cert-manager, ingress-nginx, MetalLB - infrastructure the
apps depend on but never touch directly) and `workloads/` (Kafka, Redis,
OpenSearch, and the three `todo-*` apps, once each exists). The root
`Application`'s `directory.recurse: true` picks up both subdirectories
automatically - adding a workload later means dropping a YAML file into
`workloads/`, never editing the root `Application`.

`root-app.yaml` itself lives at `infrastructure/argocd/root-app.yaml`,
one level above `applications/`, specifically so the root `Application`'s
own recursive directory scan of `applications/` never also discovers and
reconciles `root-app.yaml` as one of its own children.

**AppProjects:** deferred. Every `Application` in this repo uses ArgoCD's
built-in `default` project for now (`infrastructure/argocd/projects/` is
still empty). A custom `AppProject` earns its keep once workloads actually
need different RBAC or destination restrictions between categories - the
`platform/`/`workloads/` folder split already gives organizational
separation without it, and introducing scoped projects before there's a
real isolation need would be unverified extra bootstrap-ordering
complexity (an `Application` referencing a not-yet-existing `AppProject`)
for no present benefit.

## Alternatives Considered

- **Flat `applications/` directory**, no category split. Rejected: the
  backlog already names six-plus future workloads (Kafka, Redis,
  OpenSearch, three apps) beyond today's three platform components: a flat
  directory would only distinguish "platform" from "workload" by reading
  each file's name, not by structure.
- **Custom `platform` AppProject from the start**, restricting it to
  infra namespaces. Rejected for now per "AppProjects" above - no current
  requirement it would actually enforce, and it adds an `Application` ->
  `AppProject` existence-ordering dependency to the bootstrap path that
  isn't otherwise needed yet.
- **Root `Application` living inside `applications/`** (self-referential
  app-of-apps, a pattern ArgoCD does support). Rejected only for clarity
  in a learning project - keeping it one level up avoids having to explain
  why an `Application` managing itself is safe and intended, for no
  behavioral benefit here.

## Consequences

Positive:
- Adding Kafka/Redis/OpenSearch/the three apps later requires zero changes
  to `root-app.yaml` or any existing platform manifest - purely additive.
- The one non-GitOps step (seeding the root `Application`) is automated
  and idempotent (`kubectl apply`), not a manual click-through, and is
  isolated to a single Ansible role separate from ArgoCD's own install.

Negative:
- Two different "how does this get onto the cluster" mechanisms now exist
  side by side (Ansible seeds ArgoCD and the root `Application`; ArgoCD
  owns literally everything else) - easy to misremember which one applies
  when debugging a stuck sync.
- Revisiting the AppProject decision later means retrofitting `project:`
  references onto every existing `Application`, rather than having started
  with them - an accepted cost given there's no concrete need for them
  yet.

## Status

Accepted
