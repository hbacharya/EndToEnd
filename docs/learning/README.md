[← Back to docs index](../../README.md)

# Learning notes

**Start here for deployment:** [Build and delivery](../architecture/build-and-delivery.md)
walks through how a code change reaches QA and what each component does.

## Concepts

| Concept | Covers |
| --- | --- |
| [`agentic-coding`](concepts/agentic-coding.md) | How `CLAUDE.md` / `AGENTS.md` / `ai/*.md` instruct the agent, and the difference between the model's context window (1M tokens) and account-level usage limits. |
| [`ansible`](concepts/ansible.md) | Agentless config management, inventory/playbooks/roles, idempotency, cross-host `hostvars`, and why `command`/`shell` need care with quoting. |
| [`argocd`](concepts/argocd.md) | GitOps, Applications/Projects, sync, and the bootstrapping paradox of deploying the thing that deploys everything else. |
| [`cert-manager`](concepts/cert-manager.md) | Issuer/ClusterIssuer/Certificate, and the self-signed CA bootstrap chain for environments with no real public domain. |
| [`docker`](concepts/docker.md) | Images and containers, Dockerfiles and multi-stage builds, digests, hardening, and the registry and image pull secret. |
| [`github-actions`](concepts/github-actions.md) | Workflows, jobs and runners, concurrency, secrets, pinned actions, vulnerability scanning and Dependabot. |
| [`helm`](concepts/helm.md) | Charts, releases, values, and the `values-qa.yaml`/`values-live.yaml` pattern behind "Build Once, Deploy Many." |
| [`ingress-nginx`](concepts/ingress-nginx.md) | What an Ingress controller actually does, `ingressClassName`, and ingress-nginx's own annotation-based config. |
| [`k3s`](concepts/k3s.md) | What k3s bundles vs. kubeadm, `server`/`agent` terminology, the token-based join, and why some bundled defaults (Traefik, ServiceLB) got disabled here. |
| [`kubernetes`](concepts/kubernetes.md) | A living glossary of core object-model concepts (Pod, Service, Ingress, taints, Jobs, resource limits, readiness) as this project actually encounters them. |
| [`kustomize`](concepts/kustomize.md) | Base and overlays, the image tag override, generated ConfigMaps, rendering, and how ArgoCD uses it. |
| [`metallb`](concepts/metallb.md) | Why bare-metal clusters need a `LoadBalancer` IP provider at all, `IPAddressPool`, and Layer 2 vs. BGP announcement modes. |
| [`qa-vm-provisioning`](concepts/qa-vm-provisioning.md) | What a golden image is, Hyper-V VM/disk concepts (virtual switches, VM generations, disk types, WinRM), cloud-init personalization (the NoCloud datasource), and Windows-side tooling for inspecting/converting VM disk images (7-Zip, WSL2, `qemu-img`) - everything involved in getting a QA VM to exist. |
| [`terraform`](concepts/terraform.md) | Providers, resources, modules, state, and the command lifecycle, mapped directly onto `infrastructure/terraform/environments/qa`. |
| [`tls`](concepts/tls.md) | Certificate/CA/chain-of-trust/trust-store fundamentals, ACME, and what Let's Encrypt actually is - tool-agnostic, the basis `cert-manager.md` builds on. |
| [`wsl2`](concepts/wsl2.md) | What WSL2 actually is, checking for/installing it, scripting past the interactive first-run wizard, the `/mnt/c` "world-writable" gotcha, and reusing an unlocked SSH key across separate `wsl` invocations. |

## Howto

| File | Covers |
| --- | --- |
| [`inspect-edit-vhdx-from-windows.md`](howto/inspect-edit-vhdx-from-windows.md) | Copy-pasteable recipe for browsing/editing a VM disk image from Windows (7-Zip, WSL2), without booting it. |
| [`claude-code-session-best-practices.md`](howto/claude-code-session-best-practices.md) | A working checklist for running an effective agentic session, distilled from feedback on this project's first one. |
