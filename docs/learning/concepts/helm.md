[← Back to learning index](../README.md)

# Helm concepts

Notes from installing ArgoCD via Helm (session 003) - see
[`docs/runbooks/qa-argocd.md`](../../runbooks/qa-argocd.md)
for the operational how-to, and
[`docs/adr/ADR-008`](../../adr/ADR-008-argocd-qa-sizing-and-disabled-components.md)
for why this project's specific values were chosen.

---

## What Helm actually is

A package manager for Kubernetes, in roughly the same sense `apt` or `npm`
are package managers for their ecosystems. A **chart** is the package: a
bundle of Kubernetes manifest templates plus a schema for the values that
fill them in. A **release** is one installed instance of a chart in a
cluster, with its own name and revision history. **Values** are the
configuration you supply on top of a chart's defaults.

Without Helm, installing something like ArgoCD means downloading a large
static YAML manifest (or several) and applying it with `kubectl apply -f`,
with no clean way to parameterize it for your environment, no revision
history, and no easy uninstall. Helm turns that into:
`helm upgrade --install <name> <chart> -f <your-values>` - repeatable,
parameterized, and reversible (`helm uninstall`, or roll back to a
previous revision).

## Chart repositories

A **repository** is just an index of available charts at a URL -
`helm repo add <name> <url>` registers one locally, `helm repo update`
refreshes the index. This project uses the official Argo project's
repository:
```bash
helm repo add argo https://argoproj.github.io/argo-helm
helm repo update
```
after which `argo/argo-cd` refers to that repo's `argo-cd` chart
specifically.

## `helm upgrade --install`, not `helm install`

`helm install` fails outright if a release with that name already
exists - fine for a true one-time install, unnecessarily fragile for an
idempotent, re-runnable Ansible role. `helm upgrade --install` does the
right thing either way: installs if the release doesn't exist yet,
upgrades in place if it does. This is the Helm equivalent of the "check
first, only act if needed" idempotency pattern every other tool in this
stack (Terraform, Ansible, k3s's own install script) follows in its own
way.

## Values files and per-environment config

A chart ships its own `values.yaml` with sensible defaults; anything
passed via `-f <file>` or `--set` merges on top, overriding just the keys
specified. This project's convention (already established for the app
Helm charts, and now extended to ArgoCD's own install) is one values file
per environment - `values-qa.yaml`, and eventually `values-live.yaml` - so
the *chart and image never change between environments, only the
configuration does*. This is the concrete mechanism behind "Build Once,
Deploy Many": the same `argo/argo-cd` chart version installs identically
everywhere, with QA and LIVE only differing in resource sizing, replica
counts, and which optional components are enabled.

## Why this project uses Helm exclusively (no Kustomize)

`ai/deployment-standards.md` settles this already - Helm is the only
packaging format for workloads, third-party and in-house alike; not
something to re-derive here. Worth knowing conceptually why the two tools
get compared at all: Kustomize patches existing plain YAML (no templating
language, no packaging/versioning of its own), where Helm packages
parameterized templates as a distributable, versioned unit. Using both for
different things (as the standards doc's Folder Map note mentions as a
possible future direction - Helm for third-party charts, Kustomize for
this project's own images) is a legitimate pattern elsewhere; this project
just hasn't adopted it.

## Mapped onto this project

- `infrastructure/helm/argocd/values-qa.yaml` - QA-specific overrides for
  the official `argo-cd` chart (resource sizing, `dex`/`notifications`
  disabled - see
  [`ADR-008`](../../adr/ADR-008-argocd-qa-sizing-and-disabled-components.md)).
- `infrastructure/ansible/roles/argocd_bootstrap/tasks/main.yml` - the
  actual `helm repo add`/`helm upgrade --install` invocations, run on
  `qa-control-plane` itself.
- `infrastructure/helm/todo-{api,ui,worker}` (Folder Map, not yet built) -
  where this project's own app charts will eventually live, each with its
  own `values-qa.yaml`/`values-live.yaml` pair.
