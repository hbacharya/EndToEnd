[← Back to runbook index](README.md)

# Runbook: QA Platform Ingress (cert-manager, ingress-nginx, MetalLB, App-of-Apps)

Once the App-of-Apps root `Application` is seeded (the last step of
[`qa-argocd.md`](qa-argocd.md)), ArgoCD installs MetalLB, cert-manager,
and ingress-nginx, then exposes its own UI at `https://argocd-qa.local` -
entirely through GitOps sync, no further Ansible involved. Config lives in
`infrastructure/argocd/` (the `Application` manifests) and
`infrastructure/helm/{metallb-config,cert-manager-config,argocd-ingress}`
(local charts for cluster resources with no upstream chart to install them
from).

## Prerequisites

- ArgoCD from [`qa-argocd.md`](qa-argocd.md), installed *and* with its
  root `Application` already applied (that runbook's last step).
- **ArgoCD registered with read access to this private repo** - see
  "Repository access" immediately below. Without this, the root
  `Application` sits at `SYNC STATUS: Unknown` forever and none of the
  child `Application`s in this runbook ever get created.

### Repository access (one-time, per cluster)

`hbacharya/EndToEnd` is a private repo, so ArgoCD needs an explicit
credential before it can clone it - see
[`docs/adr/ADR-011-argocd-private-repo-access-via-deploy-key.md`](../adr/ADR-011-argocd-private-repo-access-via-deploy-key.md)
for why this is a deploy key rather than a token. This touches real
credential material, so run it yourself rather than through an AI coding
assistant - same reasoning as the hosts-file/CA/password steps elsewhere
in these runbooks.

**1. Generate a dedicated keypair on `qa-control-plane`** (no passphrase -
ArgoCD's `repo-server` reads this non-interactively, with no agent
involved):

```bash
ssh ubuntu@192.168.1.201
ssh-keygen -t ed25519 -f ~/.ssh/argocd_repo_deploy_key -C "argocd-qa-repo-access" -N ""
cat ~/.ssh/argocd_repo_deploy_key.pub
```

**2. Add the printed public key as a read-only Deploy Key on GitHub**:
repo Settings -> Deploy keys -> Add deploy key. Paste the public key,
leave **"Allow write access" unchecked** (read-only).

**3. Create the credential as a Kubernetes Secret**, labeled the way
ArgoCD expects for repository credentials:

```bash
kubectl create secret generic repo-endtoend \
  --namespace argocd \
  --from-literal=type=git \
  --from-literal=url=git@github.com:hbacharya/EndToEnd.git \
  --from-file=sshPrivateKey=/home/ubuntu/.ssh/argocd_repo_deploy_key

kubectl label secret repo-endtoend -n argocd argocd.argoproj.io/secret-type=repository
```

The `url` here must exactly match the `repoURL` used in every
`Application` manifest (`git@github.com:hbacharya/EndToEnd.git`, not the
`https://` form) - ArgoCD matches credentials to `Application`s by that
string.

**4. Confirm ArgoCD picked it up**:

```bash
kubectl -n argocd get applications
```

`root-app-of-apps` should move off `SYNC STATUS: Unknown` within a minute
or so. If it stays `Unknown`, check `kubectl -n argocd describe application
root-app-of-apps`'s `Conditions` for the actual error - a common one on a
first-ever SSH clone is a host-key verification failure if GitHub's SSH
host key isn't already in ArgoCD's known-hosts config; if you hit that,
say so and we'll add it.

(Optional cleanup once step 3 succeeds: `rm ~/.ssh/argocd_repo_deploy_key*`
on the VM - the key now lives in the cluster as a Secret, so the copy on
disk is no longer needed.)

## Standard workflow

**1. Watch ArgoCD sync everything in**, from an SSH session on the
control-plane:

```bash
ssh ubuntu@192.168.1.201
kubectl -n argocd get applications
```

You should see `root-app-of-apps` itself, plus, in order as they sync:
`metallb` and `cert-manager` first (sync-wave 0), then `metallb-config`,
`cert-manager-config`, and `ingress-nginx` (sync-wave 1), then
`argocd-ingress` (sync-wave 2 - it needs `cert-manager-config`'s
`ClusterIssuer` and `ingress-nginx`'s `IngressClass` from wave 1 to
already exist). Re-run the `get applications` command until all seven show
`Synced`/`Healthy` - this can take a couple of minutes on first sync
(pulling several container images).

**2. Confirm MetalLB handed ingress-nginx a real external IP:**

```bash
kubectl -n ingress-nginx get svc ingress-nginx-controller
```

`EXTERNAL-IP` should be an address in `192.168.1.210-220` (not
`<pending>`) - see
[`docs/adr/ADR-009-ingress-nginx-exposure-via-metallb.md`](../adr/ADR-009-ingress-nginx-exposure-via-metallb.md).

**3. Confirm ArgoCD's own ingress and certificate came up:**

```bash
kubectl -n argocd get ingress
kubectl -n argocd get certificate   # READY should become True
```

## Manual steps (admin rights required on your Windows machine)

Same pattern as the ssh-agent unlock and ArgoCD password retrieval in
[`qa-argocd.md`](qa-argocd.md) - these need to be run by you directly, not
by an AI coding assistant, regardless of which tool you're using (see
"Known gotchas" below for why the CA export specifically may also get
blocked even if you ask the assistant to run it).

**A. Add the hosts-file entry**, once you have the `EXTERNAL-IP` from step
2 above. In an elevated PowerShell:

```powershell
Add-Content -Path C:\Windows\System32\drivers\etc\hosts -Value "<EXTERNAL-IP> argocd-qa.local"
```

**B. Export the CA and import it into Windows' trusted root store**, so
`https://argocd-qa.local` (and every future `*.local` ingress backed by
the same `ClusterIssuer`) shows a trusted padlock with no click-through
warning:

```bash
# on qa-control-plane, via SSH
kubectl -n cert-manager get secret qa-lab-ca-secret -o jsonpath='{.data.ca\.crt}' | base64 -d > qa-lab-ca.crt
```

Copy `qa-lab-ca.crt` from the VM to your Windows machine (e.g. `scp
ubuntu@192.168.1.201:qa-lab-ca.crt .` from a Windows/WSL2 terminal), then
in an elevated PowerShell or Command Prompt:

```powershell
certutil -addstore -f "Root" qa-lab-ca.crt
```

Restart your browser, then browse to `https://argocd-qa.local` - it
should show a trusted padlock with no warning, and log in exactly as
described in [`qa-argocd.md`](qa-argocd.md#verifying-it-worked--logging-in).

## Design decisions

- [`docs/adr/ADR-009-ingress-nginx-exposure-via-metallb.md`](../adr/ADR-009-ingress-nginx-exposure-via-metallb.md) -
  MetalLB over NodePort for `LoadBalancer` IPs.
- [`docs/adr/ADR-010-argocd-app-of-apps-structure.md`](../adr/ADR-010-argocd-app-of-apps-structure.md) -
  bootstrap mechanism (merged into one Ansible playbook run - see that
  ADR's "Bootstrap" section), `platform/`/`workloads/` folder split,
  AppProjects deferred.
- **ArgoCD's own ingress is a bolt-on `Application`
  (`infrastructure/helm/argocd-ingress`), not part of the `argo-cd` Helm
  release.** An earlier version of this runbook added `server.ingress` and
  `configs.params."server.insecure"` directly into
  `infrastructure/helm/argocd/values-qa.yaml`, which worked but meant
  *any* change to that section required re-running
  `argocd-bootstrap.yml` by hand, since nothing watches that file for
  drift (it's a plain `helm upgrade`, not an ArgoCD-managed sync).
  Switched instead to a separate `Ingress` + `Certificate` that simply
  points at the already-existing `argocd-server` Service - this needs no
  change to the `argo-cd` release at all, so it's just another
  `Application` ArgoCD syncs like any other, with zero further Ansible
  involvement, ever. The trade-off: `argocd-server` keeps serving its own
  internal self-signed TLS (unchanged), so ingress-nginx has to
  re-encrypt to it on the backend leg and be told not to verify that
  unrelated cert (`nginx.ingress.kubernetes.io/backend-protocol: "HTTPS"`
  + `.../proxy-ssl-verify: "off"`) - two TLS hops instead of one, in
  exchange for never touching ArgoCD's own Helm values again.
- The self-signed `ClusterIssuer` itself (rather than a real CA) is not a
  new decision made in this runbook - see `ai/deployment-standards.md`'s
  "TLS" section, decided before this session.
- Importing the CA into Windows' trust store, rather than clicking through
  a browser warning on every visit, was a deliberate choice for this
  session (a lab you'll open often) - see session notes for the
  discussion. It's a per-workstation, per-user choice, not something that
  belongs in cluster config: nothing in this repo depends on whether any
  given person imported it.

## Known gotchas hit while building this

- **MetalLB's Service annotation changed prefixes.** Older docs/examples
  use `metallb.universe.tf/address-pool`; the current key is
  `metallb.io/address-pool`. Only matters if you have more than one
  `IPAddressPool` (with a single pool, as here, MetalLB auto-assigns from
  it and the annotation is informational).
- **ArgoCD's login flow can trip ingress-nginx's default proxy buffer
  size**, causing a post-login redirect loop - a known, commonly hit
  issue when putting any ingress in front of ArgoCD, not specific to this
  cluster. Worked around with
  `nginx.ingress.kubernetes.io/proxy-buffer-size: "128k"` on the Ingress
  (`infrastructure/helm/argocd-ingress/templates/ingress.yaml`).
- **Retrieving the CA secret (step B) may get blocked by an AI coding
  assistant's own safety classifier**, the same way retrieving ArgoCD's
  initial admin password did in [`qa-argocd.md`](qa-argocd.md#known-gotchas-hit-while-building-this) -
  decoding a Kubernetes Secret and writing it to a file reads as
  credential exfiltration to an automated classifier, even though it's
  your own CA cert (not a private key, and not actually secret - a CA
  *certificate* is meant to be distributed) for your own lab cluster.
  Worth running this step yourself if the assistant declines.
- **A change to `root-app.yaml` in git does nothing on its own.** Unlike
  every other `Application` in this repo, it's not recursively synced by
  ArgoCD (that's the point - see ADR-010), so editing it (e.g. its
  `repoURL`) requires re-running `ansible-playbook argocd-bootstrap.yml`
  to actually push the change to the cluster. Symptom if forgotten:
  `kubectl describe application root-app-of-apps` keeps showing the *old*
  `Spec.Source` values no matter how long you wait or how many times you
  force a refresh.
- **ArgoCD only syncs what's actually on the remote.** If `SYNC STATUS`
  shows `app path does not exist` (or the whole tree is missing) even
  after repo credentials are confirmed working, check whether the branch
  has actually been pushed to GitHub - local, uncommitted, or unpushed
  changes are invisible to ArgoCD no matter how correct they are on disk.

## Not yet done

- Custom ArgoCD `AppProject`s - deferred, see ADR-010.
- Kafka, Redis, OpenSearch, and the three `todo-*` apps -
  `infrastructure/argocd/applications/workloads/` is still empty; each
  gets its own `Application` manifest once actually ready to deploy.
- `values-live.yaml` for any of today's new charts - LIVE (EKS) doesn't
  exist yet.
