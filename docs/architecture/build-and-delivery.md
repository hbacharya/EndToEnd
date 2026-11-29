[← Back to architecture index](README.md)

# Build and Delivery

How a code change becomes a running app in QA, and which component does what. The
reasoning behind the design is in
[`ADR-002`](../adr/ADR-002-deployment-promotion-via-gitops-repo.md).

---

## The big picture

CI never touches the cluster: it publishes images and records which one to run, and
ArgoCD does the rest from inside the cluster.

```mermaid
flowchart LR
    dev[Developer] -- "pull request, merge" --> app[(EndToEnd repo)]
    app --> ci[GitHub Actions]
    ci -- "push images" --> ghcr[(ghcr.io)]
    ci -- "write commit SHA" --> gitops[(todo-gitops repo)]

    subgraph qa[QA k3s cluster]
        argocd[ArgoCD] -- "apply manifests" --> pods[todo-ui and todo-api]
    end

    argocd -- "watches" --> gitops
    pods -- "pull images" --> ghcr
```

## From code change to running app

Eight steps, of which you do only the first two. They apply to changes that affect the
apps or the pipeline; other changes don't start CI.

1. **You open a pull request.** CI tests the code, then builds and scans both images.
   Nothing is published.
2. **You merge into `main`.** This starts a new CI run.
3. **CI publishes the images.** It tests again, builds each image, scans it and pushes it
   to ghcr.io, tagged with the commit SHA.
4. **CI promotes to QA.** It writes that SHA into the QA overlays in `todo-gitops`, as a
   commit named `qa: deploy <sha>`.
5. **ArgoCD notices the commit,** usually within a few minutes.
6. **ArgoCD applies the change.** Kustomize combines the base manifests with the QA
   settings, and ArgoCD applies the result to the cluster.
7. **Kubernetes replaces the pods.** It pulls the new images and starts new pods. Each
   old pod keeps serving until its replacement is ready.
8. **The new version is live** at `https://todo-qa.local`.

## What CI does

One workflow, `.github/workflows/ci.yml`, with a different result on a pull request and
on `main`.

| Order | Job | What it does | Pull request | `main` |
| --- | --- | --- | --- | --- |
| 1 | API build and test | Builds and tests the .NET solution | Runs | Runs |
| 1 | UI lint, test and build | Lints, tests, builds and audits npm packages | Runs | Runs |
| 2 | Image (api), Image (ui) | Builds and scans the image | No push | Pushes |
| 3 | Promote to QA | Writes the commit SHA to `todo-gitops` | Skipped | Runs |

- **Failure stops the line:** a job starts only if the jobs before it passed.
- **Both apps move together:** if either image fails, neither is promoted.
- **Only relevant changes run CI:** it starts for changes in `apps/api`, `apps/ui`, the
  workflow or the promotion script. A change to either app builds and redeploys both.
- **One run at a time:** runs on `main` never overlap, so an older merge cannot overwrite
  a newer one.

## Components and responsibilities

Each component has one job.

| Component | Responsibility |
| --- | --- |
| `EndToEnd` repository | Source code, Dockerfiles, CI workflow and platform setup |
| GitHub Actions | Tests, builds, scans, publishes and promotes |
| Docker | Packages each app and its runtime into an image |
| Grype | Blocks images with a high or critical vulnerability that has a fix |
| ghcr.io | Stores the private images |
| `todo-gitops` repository | Records what should be running in each environment |
| Kustomize | Combines shared manifests with environment settings |
| ArgoCD | Keeps the cluster matching `todo-gitops` |
| Kubernetes (k3s) | Runs the pods, checks their health and restarts them |
| MetalLB | Gives the ingress controller an IP address on the local network |
| ingress-nginx | Receives requests, ends TLS and routes to the right app |
| cert-manager | Issues the certificate for `todo-qa.local` |
| Dependabot | Proposes updates to actions, base images and packages (paused for now) |

## How ArgoCD finds the apps

ArgoCD follows a chain of `Application`s, so adding an app needs no manual step in the
cluster.

```mermaid
flowchart LR
    root["root app (EndToEnd)"] --> group["todo-apps-qa (EndToEnd)"]
    group --> api["todo-api (todo-gitops)"]
    group --> ui["todo-ui (todo-gitops)"]
    api --> apiManifests[API manifests]
    ui --> uiManifests[UI manifests]
```

## How a request reaches the app

One host name serves both apps, split by path.

```mermaid
flowchart LR
    browser[Browser] -- "https://todo-qa.local" --> ingress[ingress-nginx]
    ingress -- "/" --> ui["todo-ui (nginx, static files)"]
    ingress -- "/api" --> api["todo-api (ASP.NET Core)"]
```

- TLS ends at the ingress, using a certificate issued by the QA lab CA.
- The UI calls the API with relative URLs, so the same image works in any environment.

## Containers

Two images, both running as a non-root user with a read-only root filesystem and no
Linux capabilities.

| Image | Runtime base | User | Port | Health |
| --- | --- | --- | --- | --- |
| `todo-api` | .NET 10 ASP.NET, chiseled | 1654 | 8080 | `/health/live`, `/health/ready` |
| `todo-ui` | nginx on Alpine | 101 | 8080 | `/healthz` |

## Keys and tokens

Each credential has one purpose, and none is stored in a repository.

| Credential | Used by | Allows | Stored in |
| --- | --- | --- | --- |
| `GITHUB_TOKEN` | Image jobs | Pushing images | Created by GitHub for each run |
| `GITOPS_DEPLOY_KEY` | Promote to QA | Reading and writing `todo-gitops` | `EndToEnd` Actions secret |
| `repo-endtoend` | ArgoCD | Reading `EndToEnd` | Cluster, `argocd` namespace |
| `repo-todo-gitops` | ArgoCD | Reading `todo-gitops` | Cluster, `argocd` namespace |
| `ghcr-pull` | Kubernetes | Pulling images; its token expires | Cluster, `todo` namespace |
