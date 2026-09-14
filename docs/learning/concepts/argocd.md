[← Back to learning index](../README.md)

# ArgoCD concepts

ArgoCD is a Kubernetes-native GitOps continuous-delivery tool: it runs
inside a cluster and continuously reconciles the cluster's actual state
to match what's declared in a Git repository. This is a glossary of its
core concepts.

---

## GitOps

Instead of a CI pipeline *pushing* changes into a cluster (`kubectl
apply` as a deploy step), a GitOps controller running *inside* the
cluster continuously *pulls* from a Git repository and reconciles the
cluster to match what it finds there.

- The desired state itself is just plain YAML manifests or Helm
  charts/values, checked into Git like any other code - the same
  artifacts you'd otherwise hand to `kubectl apply` or `helm install`
  manually, just committed instead of run by hand.
- Drift gets corrected automatically, not just at deploy time.
- "What's actually running" is always answerable by "whatever the repo
  currently says," not by trusting that some past deploy job actually
  succeeded.
- ArgoCD is that controller.

## Application and Project

Two custom resources ArgoCD adds to the cluster to describe what it
manages and who's allowed to touch it.

- An **Application** declares a *source* (a Git repo + path + revision,
  or a Helm chart) and a *destination* (a cluster + namespace); ArgoCD
  continuously compares the two and reconciles any difference.
- A **Project** (`AppProject`) is a grouping/RBAC boundary over a set of
  Applications - which repos/clusters/namespaces its Applications are
  allowed to target, and who can act on them.
- **Common trip-up:** every Application belongs to a project whether you
  think about it or not - if you're not deliberately using a custom one,
  it's simply assigned ArgoCD's built-in `default` project, which imposes
  no restrictions.
- A custom `AppProject` earns its keep once different groups of
  Applications actually need different RBAC or destination restrictions -
  introducing one before that need exists just adds an
  Application-depends-on-AppProject ordering concern for no real benefit.

## Pinning a version with `targetRevision`

This installs ingress-nginx pinned to chart version `4.15.1` - the same
thing Helm's own `--version` flag pins:
```yaml
spec:
  source:
    repoURL: https://kubernetes.github.io/ingress-nginx
    chart: ingress-nginx
    targetRevision: 4.15.1   # <- here
```

- `targetRevision` is the field on an Application's `source` that pins
  exactly which version it tracks. It doesn't move to whatever the
  vendor publishes next unless this line is deliberately edited and
  committed.
- An Application's `source` isn't limited to a remote Helm chart repo
  like this one:
  - A **remote Helm chart**, as above - `repoURL` (the chart repo) +
    `chart` (which chart) + `targetRevision` (the chart version).
  - A **plain Git directory** - `repoURL` (the git repo) + `path`
    (which folder) instead of `chart`, and `targetRevision` as a branch,
    tag, or commit SHA instead of a version - the way the App of Apps
    root Application above does.
- ArgoCD isn't watching continuously - the controller reconciles every
  Application on a timer (a few minutes by default), re-fetching the
  source at its pinned revision and diffing it against the live cluster.
  A manual sync (CLI or UI) triggers an immediate check outside that
  timer.
- **Version pinning isn't content pinning:** a pinned version number is
  only as trustworthy as the remote source's promise not to change what
  it points to.
  - A chart repository is expected to keep a published version's content
    immutable, but nothing actually enforces that.
  - If an upstream chart repo ever served different content under the
    same version (a mistake, or a compromised upstream), `selfHeal`
    would apply that change automatically on the next reconcile, with no
    review step.
  - Mirroring third-party charts into your own repo/registry, rather
    than always referencing the upstream source live, removes this risk
    entirely.

## Sync

**Sync** is the reconcile action - compare desired (Git) state to live
(cluster) state, and apply whatever's different.

- Can be automatic (ArgoCD syncs the moment it detects drift) or manual
  (someone clicks/triggers it) - a policy choice per Application, not a
  global setting.
- Automatic sync has two independent flags: `prune` (delete resources
  removed from Git) and `selfHeal` (revert manual cluster edits back to
  match Git).
- "OutOfSync" is ArgoCD's status for "Git and the cluster currently
  disagree," not necessarily an error - it's just the normal state
  between a Git change and the next reconcile.
- **Sync Status vs. Health Status:** two separate axes - Synced/OutOfSync
  means "does the cluster match Git," Healthy/Progressing/Degraded means
  "is it actually working." An Application can be Synced but Degraded, or
  OutOfSync but still Healthy.
- **Common trip-up:** sync fails outright if the destination namespace
  doesn't already exist, unless `syncOptions: [CreateNamespace=true]` is
  set.

## Sync waves

A way to order multiple Applications (or resources within one) into
sequential phases, for the cases where one genuinely depends on another
existing first.

- Set via the `argocd.argoproj.io/sync-wave` annotation - lower numbers
  sync first, default is `0`.
- ArgoCD waits for everything in a wave to report **Healthy**, not just
  "applied," before starting the next wave - so a later wave that
  depends on an earlier one's resources actually being ready won't race
  ahead of them.
- **Common trip-up:** without waves, a group of Applications syncs in no
  particular guaranteed order - harmless for independent Applications,
  but breaks anything with a real dependency between them, since
  Kubernetes rejects a custom resource whose CRD doesn't exist yet.
- Example: a chart that installs a CRD goes in an earlier wave; a chart
  that creates custom resources of that CRD's type goes in a later wave -
  guaranteeing the CRD is already established before the CR is applied.

## App of Apps

A pattern where one root Application's source is itself a directory of
*other* Application manifests - syncing the root creates and updates
every child Application it finds inside.

- Useful for bootstrapping many workloads from a single entry point
  rather than manually creating each Application by hand.
- Adding a new workload later just means dropping a new Application
  manifest into that directory - no change to the root Application
  itself is needed.
- A common refinement: split that directory into subfolders (e.g.
  platform infrastructure the workloads depend on, versus the workloads
  themselves) purely for organization - the root Application recurses
  into all of them regardless of how deep the folder nesting goes.
- The root Application manifest itself is typically kept *outside* the
  directory it recurses into, so its own recursive scan never discovers
  and tries to reconcile itself as one of its own children.

## The bootstrapping paradox

ArgoCD is supposed to own every workload's deployment - but something
has to deploy *ArgoCD itself* first, since it can't manage its own
installation before it exists.

- Resolved with two one-time steps, run in order, both outside GitOps:
  1. Install ArgoCD itself directly (e.g. a plain Helm install) - a
     deliberate exception to "ArgoCD owns everything," not a loophole in
     it.
  2. Apply the root **App of Apps** Application directly too (e.g. a
     single `kubectl apply`) - the same paradox one level up, since
     ArgoCD doesn't know that Application exists yet either.
- From that point on, the root Application manages itself and everything
  beneath it - those two one-time steps are the only things that ever
  bypass GitOps; everything else genuinely goes through ArgoCD as an
  Application.

## Accessing the UI

What's needed to reach and log into ArgoCD's UI.

- ArgoCD serves its UI/API over HTTPS with a self-signed certificate out
  of the box - nothing to configure for that part.
- Reaching it over Ingress instead of `kubectl port-forward` needs a few
  pieces in place first:
  1. An **Ingress controller** (e.g. ingress-nginx), to actually route
     incoming traffic.
  2. A **TLS certificate** for whatever hostname ArgoCD will be served
     on, issued by whatever CA is in use (e.g. cert-manager with a
     self-signed `ClusterIssuer`, for a lab with no real public domain).
  3. An **Ingress resource** for the ArgoCD server, referencing that host
     and certificate.
  4. Since a made-up hostname isn't publicly resolvable, a matching entry
     in the local machine's hosts file (`/etc/hosts`, or
     `C:\Windows\System32\drivers\etc\hosts` on Windows) pointing that
     hostname at the cluster's Ingress IP.
- Once all four exist, the UI is reachable at `https://<that hostname>`
  directly - `kubectl get ingress -n argocd` shows exactly what host it's
  listening on.
- **Login:** the default username is `admin`; its initial password is
  auto-generated and stored in a Secret rather than set to anything
  predictable:
  ```bash
  kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
  ```

## Authenticating to a private repository

ArgoCD's repo-server has to clone the Git repo holding its Application
manifests - a private repo needs a registered credential for that, since
ArgoCD gets no special access by default. A common approach, using a
GitHub **deploy key** over SSH:

1. Generate a keypair just for this purpose, separate from any other SSH
   key already in use:
   ```bash
   ssh-keygen -t ed25519 -f argocd-repo-key -N ""
   ```
2. On GitHub, go to the repo's **Settings -> Deploy keys -> Add deploy
   key**, and paste in the public half (`argocd-repo-key.pub`). Leave
   "Allow write access" unchecked - read-only is all ArgoCD needs.
3. Register the private half with ArgoCD as a Kubernetes Secret, labeled
   so ArgoCD recognizes it as a repository credential - created directly
   against the cluster, never committed anywhere, since it holds the
   private key in plain text:
   ```bash
   kubectl create secret generic private-repo-creds \
     --namespace argocd \
     --from-literal=type=git \
     --from-literal=url=git@github.com:<owner>/<repo>.git \
     --from-file=sshPrivateKey=argocd-repo-key

   kubectl label secret private-repo-creds -n argocd argocd.argoproj.io/secret-type=repository
   ```
4. Point every Application's `repoURL` that sources from this repo at the
   SSH form used above (`git@github.com:<owner>/<repo>.git`), not
   `https://` - ArgoCD matches a registered credential to an Application
   by that exact `repoURL` string, so an SSH credential only takes effect
   on an SSH-form URL.

- A deploy key is scoped to one repository by construction - unlike a
  personal access token over HTTPS, whose scope depends entirely on how
  narrowly the person creating it chose to limit it.
