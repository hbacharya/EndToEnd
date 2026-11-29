[← Back to learning index](../README.md)

# Kustomize concepts

Kustomize builds Kubernetes YAML for different environments by combining shared files
with small environment-specific changes, without a templating language.

---

## Base and overlay

The base holds what every environment shares; an overlay holds what differs in one.

```text
kustomize/todo-api/
├── base/                    # Deployment, Service
│   └── kustomization.yaml
└── overlays/qa/             # Ingress, settings, image tag
    └── kustomization.yaml
```

- Both folders contain plain YAML you could read or apply on its own.
- Adding LIVE means adding `overlays/live`, with the base unchanged.
- Our manifests live in the `todo-gitops` repository.

## `kustomization.yaml`

This file tells Kustomize which files to include and what to change.

- `resources:` lists the YAML files, or another folder such as `../../base`.
- `namespace:` puts every resource into one namespace, here `todo`.

## Image tag

The `images:` block changes which image version is deployed without editing the
Deployment.

```yaml
images:
  - name: ghcr.io/hbacharya/todo-api
    newTag: "<commit-sha>"
```

- CI changes only `newTag`. That one line is the promotion to QA.
- **The name must match:** `name` has to equal the image written in the Deployment,
  otherwise nothing is replaced and no error appears.

## Generated ConfigMaps

`configMapGenerator` creates a ConfigMap from values listed in the overlay.

- It adds a hash of the content to the name, such as `todo-api-config-bt296d4gb6`, and
  updates the references to it.
- **Config changes restart pods:** new values give a new name, which changes the
  Deployment, so Kubernetes rolls out new pods.

## Rendering

Rendering prints the final YAML without touching a cluster.

```bash
# from the todo-gitops repository
kubectl kustomize kustomize/todo-api/overlays/qa
```

- Run it before pushing a change, to see exactly what will be applied.
- `kubectl` has Kustomize built in, so nothing else needs installing.

## How ArgoCD uses it

ArgoCD renders the overlay itself and applies the result.

- An ArgoCD `Application` only has to point at the overlay folder.
- **Don't apply by hand:** our apps have self-healing on, so ArgoCD reverts manual
  changes to match git. Change git instead.

## Where we use it

We use Kustomize for our own apps and Helm for software written by others.

- Our manifests are few and ours to edit, so plain YAML with overlays is enough.
- Third-party software usually ships as a Helm chart.

## Keeping it updated

Kustomize arrives bundled with other tools, so it is upgraded with them.

- Your local version comes with `kubectl`; the version that deploys comes with ArgoCD.
