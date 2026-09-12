[← Back to docs index](../../README.md)

# Learning notes

## Concepts index

| File | Covers |
| --- | --- |
| [`terraform.md`](concepts/terraform.md) | Providers, resources, modules, state, and the command lifecycle, mapped directly onto `infrastructure/terraform/environments/qa`. |
| [`qa-vm-provisioning.md`](concepts/qa-vm-provisioning.md) | What a golden image is, Hyper-V VM/disk concepts (virtual switches, VM generations, disk types, WinRM), cloud-init personalization (the NoCloud datasource), and Windows-side tooling for inspecting/converting VM disk images (7-Zip, WSL2, `qemu-img`) - everything involved in getting a QA VM to exist. |
| [`agentic-coding.md`](concepts/agentic-coding.md) | How `CLAUDE.md` / `AGENTS.md` / `ai/*.md` instruct the agent, and the difference between the model's context window (1M tokens) and account-level usage limits. |
| [`wsl2.md`](concepts/wsl2.md) | What WSL2 actually is, checking for/installing it, scripting past the interactive first-run wizard, the `/mnt/c` "world-writable" gotcha, and reusing an unlocked SSH key across separate `wsl` invocations. |
| [`ansible.md`](concepts/ansible.md) | Agentless config management, inventory/playbooks/roles, idempotency, cross-host `hostvars`, and why `command`/`shell` need care with quoting. |
| [`kubernetes.md`](concepts/kubernetes.md) | A living glossary of core object-model concepts (Pod, Service, Ingress, taints, Jobs, resource limits, readiness) as this project actually encounters them. |
| [`k3s.md`](concepts/k3s.md) | What k3s bundles vs. kubeadm, `server`/`agent` terminology, the token-based join, and why some bundled defaults (Traefik, ServiceLB) got disabled here. |
| [`helm.md`](concepts/helm.md) | Charts, releases, values, and the `values-qa.yaml`/`values-live.yaml` pattern behind "Build Once, Deploy Many." |
| [`argocd.md`](concepts/argocd.md) | GitOps, Applications/Projects, sync, and the bootstrapping paradox of deploying the thing that deploys everything else. |

## Howto index

| File | Covers |
| --- | --- |
| [`inspect-edit-vhdx-from-windows.md`](howto/inspect-edit-vhdx-from-windows.md) | Copy-pasteable recipe for browsing/editing a VM disk image from Windows (7-Zip, WSL2), without booting it. |
| [`claude-code-session-best-practices.md`](howto/claude-code-session-best-practices.md) | A working checklist for running an effective agentic session, distilled from feedback on this project's first one. |

## Related, elsewhere in the repo

| Folder | Covers |
| --- | --- |
| [`docs/adr/`](../adr/) | The actual decisions made and why (more formal, less narrative than these notes). |
| [`docs/runbooks/`](../runbooks/) | Operational how-to for running what this project builds (start here to *do* something; come here in `docs/learning/` to *understand* it). |
