[← Back to learning index](../README.md)

# Helm concepts

Helm is a package manager for Kubernetes, in roughly the same sense
`apt` or `npm` are package managers for their own ecosystems. This is a
glossary of its core concepts.

---

## Installing the Helm CLI

The `helm` CLI is just a single binary, with nothing else to set up
before it can talk to whatever cluster your kubeconfig points at.

- Installed via a package manager (Homebrew, Chocolatey, apt, ...) or the
  official install script:
  ```bash
  curl -sfL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash
  ```
- No separate server-side component to install - `helm` reads the same
  kubeconfig `kubectl` does, and talks to the cluster's API server
  directly for everything it does.

## What Helm actually is

Three terms define almost everything Helm does.

- A **chart** is the whole package - the folder you install, version, and
  distribute as one unit (`Chart.yaml`, a `templates/` folder, a
  `values.yaml`).
- A **template** is one manifest file inside that `templates/` folder,
  with `{{ }}` placeholders in it. A chart normally holds several
  templates (a Deployment, a Service, a ConfigMap, ...), all sharing the
  same chart-wide values.
- A **release** is one installed instance of a chart in a cluster, with
  its own name and revision history.
- **Values** are the configuration supplied on top of a chart's defaults.
- Without Helm, installing something means downloading a large static
  YAML manifest (or several) and applying it with `kubectl apply -f` -
  no clean way to parameterize it per environment, no revision history,
  and no easy uninstall. Helm turns that into one repeatable, reversible
  command: `helm upgrade --install <name> <chart> -f <your-values>`.
- **A chart's templates are standard Kubernetes YAML, not a different
  format** - just with `{{ }}` placeholders substituted from values
  before it's sent to the cluster. A plain manifest:
  ```yaml
  apiVersion: apps/v1
  kind: Deployment
  metadata:
    name: my-app
  spec:
    replicas: 1
  ```
  becomes this in a chart's `templates/deployment.yaml`, plus a
  `values.yaml` supplying what fills in the blanks:
  ```yaml
  apiVersion: apps/v1
  kind: Deployment
  metadata:
    name: {{ .Values.name }}
  spec:
    replicas: {{ .Values.replicaCount }}
  ```
  ```yaml
  # values.yaml
  name: my-app
  replicaCount: 1
  ```
  `helm template <chart>` renders that combination back into the exact
  same plain YAML as the first example - nothing Helm-specific survives
  into what actually reaches the cluster.

## Chart repositories

A **repository** is just an index of available charts at a URL.

- `helm repo add <name> <url>` registers one locally; `helm repo update`
  refreshes the index.
- Example:
  ```bash
  helm repo add argo https://argoproj.github.io/argo-helm
  helm repo update
  ```
  after which `argo/argo-cd` refers to that repo's `argo-cd` chart
  specifically.

## `helm upgrade --install`, not `helm install`

The idempotent way to install a chart via automation, rather than by
hand.

- `helm install` fails outright if a release with that name already
  exists - fine for a true one-time install, unnecessarily fragile for
  anything meant to be re-run.
- `helm upgrade --install` does the right thing either way: installs if
  the release doesn't exist yet, upgrades in place if it does - the same
  "check first, only act if needed" idempotency every other tool in this
  space aims for.

## Values files and per-environment config

A chart ships its own `values.yaml` with sensible defaults; anything
passed via `-f <file>` or `--set` merges on top, overriding just the keys
specified.

- A common convention: one values file per environment
  (`values-qa.yaml`, `values-live.yaml`, etc.), so the *chart and image
  never change between environments, only the configuration does*.
  Example, one values file committed per environment, alongside the
  chart:
  ```yaml
  # values-qa.yaml
  replicaCount: 1
  ```
  ```yaml
  # values-live.yaml
  replicaCount: 3
  ```
  Installing into each environment runs the exact same command against
  the exact same chart, just pointed at that environment's file:
  ```bash
  helm upgrade --install my-app ./my-chart -f values-qa.yaml    # on the QA cluster
  helm upgrade --install my-app ./my-chart -f values-live.yaml  # on the LIVE cluster
  ```
  Nothing about the chart or the image changes between those two
  commands - only which `-f` file is passed is what makes QA end up with
  1 replica and LIVE with 3.
- This is the concrete mechanism behind "Build Once, Deploy Many": the
  same chart version installs identically everywhere, with different
  environments only differing in resource sizing, replica counts, and
  which optional components are enabled.

## Writing your own chart

A chart doesn't have to wrap third-party software - it can just as well
hold nothing but your own manifests (e.g. a single custom resource with
no upstream chart of its own), purely to get per-environment values
files instead of hand-edited YAML. It looks the same as any other chart,
just with no `dependencies:` pulling in someone else's underneath.

## Helm vs. Kustomize

The other common way to manage Kubernetes YAML across environments,
solving the same problem differently.

- **Kustomize** patches existing plain YAML - no templating language, no
  packaging or versioning of its own; you declare a base plus per-
  environment overlays that modify it.
- **Helm** packages parameterized templates as a distributable, versioned
  unit (the chart) - closer to a real package manager than a patching
  tool.
- **Common trip-up:** the two aren't mutually exclusive - using Helm for
  third-party charts and Kustomize for an organization's own manifests
  (or vice versa) is a legitimate combination some teams adopt, not a
  contradiction.
