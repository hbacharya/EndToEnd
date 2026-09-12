[← Back to cheatsheets index](README.md)

# Useful Kubernetes commands

Commands actually used while building this project so far - a running
reference, not a complete `kubectl` tutorial. Add to this as new commands
come up in future sessions rather than trying to be exhaustive now. See
[`docs/learning/concepts/kubernetes.md`](../learning/concepts/kubernetes.md),
[`k3s.md`](../learning/concepts/k3s.md), and
[`helm.md`](../learning/concepts/helm.md) for the *why* behind any of
these.

**Plain `kubectl`, no `sudo`, no `k3s` prefix** is what every example
below actually uses - verified directly on `qa-control-plane`, this works
for the `ubuntu` user with no elevation needed. That's also the form
that'll carry over to LIVE (EKS), which has no `k3s` binary and no local
root-owned kubeconfig file to sudo around at all - `kubectl` there
authenticates via an AWS-generated kubeconfig instead. Two situational
fallbacks, only if plain `kubectl` doesn't work on a given machine:
- `sudo kubectl ...` - only needed if the current user can't *read* the
  kubeconfig file (k3s defaults to locking it down; this project's
  `k3s_server` role deliberately installs with
  `--write-kubeconfig-mode 644` so this isn't needed here - see
  [`k3s.md`](../learning/concepts/k3s.md)).
- `k3s kubectl ...` - k3s-only, and only needed if a plain `kubectl`
  binary/symlink doesn't exist for some reason (k3s normally creates one
  at `/usr/local/bin/kubectl` automatically). Meaningless on LIVE/EKS,
  which has no `k3s` binary at all.

---

## Nodes

- List cluster nodes and their status; `-o wide` adds IPs, OS, kernel, and
  container runtime version:
  ```bash
  kubectl get nodes -o wide
  ```

## Pods

- List every Pod in every Namespace (`-A` = `--all-namespaces`), or just
  one specific Namespace:
  ```bash
  kubectl get pods -A
  kubectl -n argocd get pods
  ```
- Block until every matching Pod is Ready (or the timeout expires); the
  `--field-selector` excludes already-completed one-shot Job Pods, which
  would otherwise make the wait fail even though everything long-running
  is actually healthy:
  ```bash
  kubectl wait --for=condition=Ready pods --all --field-selector=status.phase!=Succeeded --timeout=180s
  ```

## Secrets

- Read and decode one field of a Secret (Secrets store values
  base64-encoded, not encrypted, at this layer):
  ```bash
  kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d
  ```

## Networking / access

- Tunnel a local port to a Service inside the cluster; `--address
  0.0.0.0` binds every interface (not just localhost) so it's reachable
  from another machine on the LAN, not just the node itself. Blocking/
  foreground by design - stays open until stopped (Ctrl+C), meant to hold
  the tunnel open for as long as it's actually being used:
  ```bash
  kubectl port-forward --address 0.0.0.0 svc/argocd-server -n argocd 8080:443
  ```

## Helm

- `helm repo add <name> <url>` / `helm repo update` - register a chart
  repository / refresh its index.
  ```bash
  helm repo add argo https://argoproj.github.io/argo-helm
  helm repo update
  ```
- `helm upgrade --install <release> <chart> -n <namespace> --create-namespace -f <values-file>` -
  install if the release doesn't exist yet, upgrade in place if it does;
  `--create-namespace` creates the target Namespace if missing.
  ```bash
  helm upgrade --install argocd argo/argo-cd --namespace argocd --create-namespace -f values-qa.yaml
  ```

## k3s install script

- `curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="<flags>" sh -` -
  install k3s in server mode with extra flags.
  ```bash
  curl -sfL https://get.k3s.io | INSTALL_K3S_EXEC="server --disable traefik --disable servicelb --write-kubeconfig-mode 644" sh -
  ```
- `curl -sfL https://get.k3s.io | K3S_URL=https://<server-ip>:6443 K3S_TOKEN=<token> sh -s - agent` -
  install k3s in agent mode, joining an existing server.
