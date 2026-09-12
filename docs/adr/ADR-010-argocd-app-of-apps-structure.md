[← Back to ADR index](README.md)

# ADR-010 ArgoCD App-of-Apps Structure

## Context

ArgoCD is meant to own every workload after bootstrap, using an
App-of-apps pattern. Building that raised three open questions:

- How does the root `Application` itself get created in the first place?
  ArgoCD can't sync a manifest it doesn't know exists yet.
- How should `infrastructure/argocd/applications/` be organized as more
  workloads (Kafka, Redis, OpenSearch, the three `todo-*` apps) get added?
- Do these workloads need custom ArgoCD `AppProject`s now, or can they
  use the built-in `default` project?

## Decision

**Bootstrap:**
- `infrastructure/argocd/root-app.yaml` is applied exactly once, via
  `kubectl apply`, automated by the `argocd_apps_bootstrap` Ansible role
  that runs right after ArgoCD itself is installed (same playbook run).
- After that one-time step, the root `Application` manages itself (it
  recurses into the same repo path it lives outside of) and everything
  beneath it.

**Layout:**
- `infrastructure/argocd/applications/` is split into `platform/`
  (cert-manager, ingress-nginx, MetalLB - infrastructure the apps depend
  on but never touch directly) and `workloads/` (Kafka, Redis, OpenSearch,
  and the three `todo-*` apps, once each exists), picked up automatically
  via the root `Application`'s `directory.recurse: true`.
- `root-app.yaml` itself lives one level above `applications/`,
  specifically so the root `Application`'s own recursive scan of
  `applications/` never discovers and reconciles `root-app.yaml` as one of
  its own children.

**AppProjects:**
- Deferred. Every `Application` in this repo uses ArgoCD's built-in
  `default` project for now (`infrastructure/argocd/projects/` is still
  empty).
- A custom `AppProject` earns its keep once workloads actually need
  different RBAC or destination restrictions between categories - the
  `platform/`/`workloads/` folder split already gives organizational
  separation without it, and introducing scoped projects before there's a
  real isolation need would just add unverified bootstrap-ordering
  complexity (an `Application` referencing a not-yet-existing
  `AppProject`) for no present benefit.

## Alternatives Considered

Layout:
- **Flat `applications/` directory**, no category split. Rejected: several
  future workloads (Kafka, Redis, OpenSearch, three apps) are already
  planned, beyond today's three platform components - a flat directory
  would only distinguish "platform" from "workload" by reading each
  file's name, not by structure.
- **Root `Application` living inside `applications/`** (self-referential
  app-of-apps, a pattern ArgoCD does support). Rejected only for clarity
  in a learning project - keeping it one level up avoids having to explain
  why an `Application` managing itself is safe and intended, for no
  behavioral benefit here.

AppProjects:
- **Custom `platform` AppProject from the start**, restricting it to
  infra namespaces. Rejected for now: no current requirement it would
  actually enforce, and it adds an `Application` -> `AppProject`
  existence-ordering dependency to the bootstrap path that isn't
  otherwise needed yet.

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
