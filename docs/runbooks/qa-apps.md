[← Back to runbook index](README.md)

# Runbook: QA Todo Apps

Deploys `todo-api` and `todo-ui` to QA at `https://todo-qa.local`. How the pieces fit
together is in [Build and delivery](../architecture/build-and-delivery.md).

Run every step that creates a key, token or secret yourself, not through an AI coding
assistant.

## Prerequisites

- [QA Platform Ingress](qa-platform-ingress.md) completed, including the CA import.
- Both VMs running. In an elevated PowerShell:
  `Start-VM -Name qa-control-plane, qa-worker`
- A private `todo-gitops` repository on GitHub.

## One-time setup

### 1. Let CI write to todo-gitops

Do this **before** the first merge to `main`. On your machine, from your home
directory so the key can never end up in a repository, pressing Enter twice for an
empty passphrase:

```bash
cd ~
ssh-keygen -t ed25519 -f todo_gitops_ci -C todo-gitops-ci
```

- `todo-gitops` → Settings → Deploy keys → add `todo_gitops_ci.pub`, **with** "Allow
  write access".
- `EndToEnd` → Settings → Secrets and variables → Actions → new repository secret
  `GITOPS_DEPLOY_KEY`, containing the whole `todo_gitops_ci` file.
- Delete both local files.

### 2. Let ArgoCD read todo-gitops

On `qa-control-plane` (`ssh ubuntu@192.168.1.201`):

```bash
ssh-keygen -t ed25519 -f ~/.ssh/todo_gitops_argocd -C argocd-qa-todo-gitops -N ""
cat ~/.ssh/todo_gitops_argocd.pub
```

Add that public key to `todo-gitops` as a second deploy key, **without** write access.
Then:

```bash
kubectl create secret generic repo-todo-gitops -n argocd \
  --from-literal=type=git \
  --from-literal=url=git@github.com:hbacharya/todo-gitops.git \
  --from-file=sshPrivateKey=$HOME/.ssh/todo_gitops_argocd
kubectl label secret repo-todo-gitops -n argocd argocd.argoproj.io/secret-type=repository
rm ~/.ssh/todo_gitops_argocd ~/.ssh/todo_gitops_argocd.pub
```

### 3. Let the cluster pull the images

On GitHub, create a **classic** personal access token with only the `read:packages`
scope and an expiry date. On `qa-control-plane`:

```bash
kubectl create namespace todo   # "AlreadyExists" is fine
read -rs -p "GHCR token: " GHCR_TOKEN; echo
kubectl create secret docker-registry ghcr-pull -n todo \
  --docker-server=ghcr.io \
  --docker-username=hbacharya \
  --docker-password="$GHCR_TOKEN"
unset GHCR_TOKEN
```

When the token expires, delete the `ghcr-pull` secret and repeat this step.

## Deploy

1. Commit and push `todo-gitops` to `main`.
2. Merge the `EndToEnd` change into `main`.
3. In `EndToEnd` → Actions, wait for the CI run to pass. A `qa: deploy <sha>` commit
   then appears in `todo-gitops`.

Until that commit exists, the pods show an image pull error. It clears by itself.

## Verify

On `qa-control-plane`:

```bash
kubectl -n argocd get applications        # todo-apps-qa, todo-api, todo-ui: Synced, Healthy
kubectl -n todo get pods,ingress,certificate
kubectl -n ingress-nginx get svc ingress-nginx-controller   # note EXTERNAL-IP
```

On your machine, in an elevated PowerShell:

```powershell
Add-Content -Path C:\Windows\System32\drivers\etc\hosts -Value "<EXTERNAL-IP> todo-qa.local"
```

Open `https://todo-qa.local`. The page should show a trusted padlock and a table of
sample todos.

## Roll back

Interim method, pending a decision: it rebuilds the image, can fail the vulnerability
scan, and is available for only 30 days after the original run.

In `EndToEnd` → Actions, re-run all jobs of the CI run for the earlier `main` commit.
