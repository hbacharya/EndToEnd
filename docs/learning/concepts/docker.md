[← Back to learning index](../README.md)

# Docker concepts

Docker packages an app and everything it needs into an image, which then runs the same
way on any machine as a container.

---

## Image and container

An image is the packaged app; a container is a running copy of it.

- An image is read-only and made of stacked layers.
- One image can start any number of containers.
- **The cluster doesn't use Docker:** k3s runs containers with containerd. This works
  because images follow a shared standard (OCI).

## Dockerfile

A Dockerfile is the recipe for building an image, one instruction at a time.

- `FROM` picks the starting image, `COPY` adds files, `RUN` executes a command at build
  time, and `ENTRYPOINT` sets what runs when the container starts.
- Docker caches each step and reuses it until its input changes.
- **Order decides build speed:** our Dockerfiles copy the dependency files
  (`*.csproj`, `package.json`) and restore packages before copying the source, so a code
  change doesn't download packages again.

## Multi-stage build

A multi-stage build compiles in one image and ships only the result in another.

- The build stage holds the tools; the runtime stage holds what the app needs to run.
- The final image is smaller and gives an attacker less to work with.

| App | Build stage | Runtime stage |
| --- | --- | --- |
| `todo-api` | .NET SDK | ASP.NET runtime, chiseled |
| `todo-ui` | Node, to run the Vite build | nginx, serving static files |

## Build context and `.dockerignore`

The build context is the folder Docker is allowed to copy files from.

- Ours are `apps/api` and `apps/ui`.
- `.dockerignore` keeps files out of the context, such as build output, tests and
  `appsettings.Development.json`.

## Tags and digests

Both identify an image, but only one is guaranteed to stay the same.

- A tag is a readable name, such as `node:26-alpine`.
- A digest is a fingerprint of the content, such as `sha256:6bd9...`.
- **A tag can move, a digest can't:** we pin base images by digest, so the same source
  builds on the same base.
- Our own images are tagged with the commit SHA, which shows which code is inside.

## Hardening

Hardening limits what someone can do after breaking into a container.

- **Non-root user:** both images run as an ordinary user.
- **Minimal base:** the chiseled .NET image has no shell and no package manager.
- **Read-only filesystem:** set by Kubernetes, with a writable `/tmp` for temporary
  files.
- **No shell in the API image:** you can't open a terminal inside it. Use the logs, or
  attach a temporary debug container with `kubectl debug`.

## One image for every environment

The image is built once, and each environment supplies its settings when it starts.

- The API reads settings such as `AllowedHosts` from environment variables.
- **Frontend settings are fixed at build time:** Vite writes `VITE_*` values into the
  JavaScript. We leave `VITE_API_BASE_URL` unset and call `/api` on the same host.

## Container registry

A registry stores images so other machines can download them.

- We use GitHub Container Registry, ghcr.io.
- An image name reads `registry/owner/name:tag`, for example
  `ghcr.io/hbacharya/todo-api:<commit-sha>`.
- Our images are private, so Kubernetes needs a credential to download them: an image
  pull secret, here named `ghcr-pull`.
- **`ImagePullBackOff`:** the cluster couldn't download the image. Usual causes are a tag
  that doesn't exist yet, or a missing or expired token.

## Trying it locally

Build and run the API from the repository root.

```bash
docker build -t todo-api:local apps/api
docker run --rm -p 8080:8080 -e AllowedHosts=localhost todo-api:local
```

Then, in a second terminal:

```bash
curl http://localhost:8080/health/live
curl http://localhost:8080/api/todos
```

- **"Invalid Hostname" response:** the API answers only to the host names in
  `AllowedHosts`, which is why the command above sets it.

## Keeping images updated

A pinned base image never changes on its own, so updates have to be proposed.

- Dependabot can open pull requests for newer base images. This is paused for now.
- The UI image also installs the latest Alpine security fixes while it's built.
