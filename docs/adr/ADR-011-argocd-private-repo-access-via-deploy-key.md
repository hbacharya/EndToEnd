# ADR-011 ArgoCD Private Repo Access via SSH Deploy Key

## Context

`hbacharya/EndToEnd` is a private GitHub repository. ArgoCD's `repo-server`
needs to clone it to read every `Application` manifest and Helm chart this
project defines - but nothing built in
[ADR-010](ADR-010-argocd-app-of-apps-structure.md) registered any
credential for ArgoCD to do that with. This surfaced only when the root
`Application` was actually applied to the real cluster: it sat at `SYNC
STATUS: Unknown` indefinitely, unable to clone the repo at all.

## Decision

Register a dedicated **SSH deploy key** with ArgoCD, read-only, scoped to
just this one repository (a GitHub deploy key is inherently repo-scoped by
GitHub itself, unlike a personal access token which relies on the person
creating it to scope it correctly). Concretely:

- A new SSH keypair is generated specifically for this purpose (not the
  same key already used for Ansible's SSH access to the cluster VMs -
  different blast radius, different purpose).
- The public half is added as a read-only Deploy Key on the GitHub repo.
- The private half is stored **only** as a Kubernetes `Secret` in the
  `argocd` namespace, labeled `argocd.argoproj.io/secret-type: repository`
  - created directly via `kubectl`, never committed to this repo, per
    `ai/security-standards.md`'s "No secrets, connection strings, or API
    keys in source control."
- Every `Application` manifest that sources from this repo (`root-app.yaml`,
  `metallb-config.yaml`, `cert-manager-config.yaml`,
  `argocd-ingress.yaml` - anything under `infrastructure/helm/` or
  `infrastructure/argocd/applications/`, as opposed to the third-party
  chart repos like `charts.jetstack.io`) has its `repoURL` changed from
  the `https://github.com/...` form to the SSH form
  (`git@github.com:hbacharya/EndToEnd.git`), since ArgoCD matches
  registered credentials to an `Application`'s `repoURL` by that URL
  string, and SSH credentials only match an SSH-form URL.

## Alternatives Considered

- **Personal Access Token over HTTPS.** Simpler (one token, no separate
  keypair to manage), and still viable if this becomes a hassle. Not
  chosen as the default here because a PAT's scope is whatever the person
  creating it chooses to grant - it's easy to over-scope (e.g. reusing an
  existing broadly-scoped token, or forgetting to limit a new one to a
  single repo), whereas a deploy key is repo-scoped by construction. Also
  keeps this project's git-related auth consistently SSH-based (Ansible's
  cluster access already uses SSH keys - see
  [ADR-007](ADR-007-ansible-ssh-auth-via-agent.md)).
- **Making the repo public.** Would remove the need for any credential at
  all, but is a much bigger decision (this repo's visibility) being made
  for the wrong reason (a build convenience) - out of scope for this ADR
  and not revisited here.

## Consequences

Positive:
- ArgoCD can now actually clone and sync this repo - unblocks every
  `Application` in `infrastructure/argocd/applications/`.
- The credential's blast radius is minimal: read-only, single-repo,
  distinct from every other credential this project uses (Ansible's SSH
  key, any future CI credentials).

Negative:
- One more manually-managed secret that exists only on the cluster
  (`kubectl -n argocd get secrets`), invisible to anyone just reading this
  repo - a necessary consequence of "no secrets in source control," but
  worth remembering if the cluster is ever rebuilt from scratch (this step
  has to be redone; it's not captured by any Ansible role or ArgoCD
  manifest, deliberately, since automating secret material itself would
  reintroduce the problem this ADR avoids).
- If the deploy key is ever rotated or revoked on GitHub, ArgoCD's sync
  will silently start failing again the same way it did before this ADR -
  worth documenting as a first thing to check if `SYNC STATUS: Unknown`
  ever reappears later.

## Status

Accepted
