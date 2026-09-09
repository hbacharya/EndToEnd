# Learning notes

Personal notes from building this project, organized by kind:

- **`concepts/`** - explanations of how things work, not tied to a specific
  problem. Read these to understand a technology; come back to them as
  reference.
- **`howto/`** - step-by-step records of getting a specific tool/setup
  working (dev environment, editor config).
- **`resources/`** - links and other external references worth keeping.

## Concepts index

A one-line summary of each - open the file for the full explanation.

- [`terraform.md`](concepts/terraform.md) - providers, resources, modules,
  state, and the command lifecycle, mapped directly onto
  `infrastructure/terraform/environments/qa`.
- [`hyperv.md`](concepts/hyperv.md) - virtual switches, VM generations, disk
  types, and why the Hyper-V Terraform provider talks over WinRM even to
  itself.
- [`cloud-init.md`](concepts/cloud-init.md) - how a cloud image gets
  personalized on first boot, the NoCloud datasource, and why *which*
  datasource actually runs isn't automatic.
- [`case-study-azure-datasource.md`](concepts/case-study-azure-datasource.md) -
  a real multi-hour bug (Ubuntu's Azure cloud image silently ignoring our
  configuration) - how it was found without booting a VM, and how it was
  fixed twice (first a targeted patch, then a better root-level choice).
- [`windows-vm-image-tooling.md`](concepts/windows-vm-image-tooling.md) -
  NTFS sparse files, reading/writing a Linux filesystem inside a VHD/VHDX
  from Windows (7-Zip, WSL2), and converting between VM disk formats
  (`qemu-img`).
- [`agentic-coding.md`](concepts/agentic-coding.md) - how `CLAUDE.md` /
  `AGENTS.md` / `ai/*.md` instruct the agent, and the difference between the
  model's context window (1M tokens) and account-level usage limits.
- [`wsl2.md`](concepts/wsl2.md) - what WSL2 actually is, checking for/
  installing it, scripting past the interactive first-run wizard, the
  `/mnt/c` "world-writable" gotcha, and reusing an unlocked SSH key across
  separate `wsl` invocations.
- [`ansible.md`](concepts/ansible.md) - agentless config management,
  inventory/playbooks/roles, idempotency, cross-host `hostvars`, and why
  `command`/`shell` need care with quoting.
- [`kubernetes.md`](concepts/kubernetes.md) - a living glossary of core
  object-model concepts (Pod, Service, Ingress, taints, Jobs, resource
  limits, readiness) as this project actually encounters them.
- [`k3s.md`](concepts/k3s.md) - what k3s bundles vs. kubeadm,
  `server`/`agent` terminology, the token-based join, and why some bundled
  defaults (Traefik, ServiceLB) got disabled here.
- [`helm.md`](concepts/helm.md) - charts, releases, values, and the
  `values-qa.yaml`/`values-live.yaml` pattern behind "Build Once, Deploy
  Many."
- [`argocd.md`](concepts/argocd.md) - GitOps, Applications/Projects, sync,
  and the bootstrapping paradox of deploying the thing that deploys
  everything else.

## Howto index

- [`inspect-edit-vhdx-from-windows.md`](howto/inspect-edit-vhdx-from-windows.md) -
  copy-pasteable recipe for browsing/editing a VM disk image from Windows
  (7-Zip, WSL2), without booting it.
- [`claude-code-session-best-practices.md`](howto/claude-code-session-best-practices.md) -
  a working checklist for running an effective agentic session, distilled
  from feedback on this project's first one.

Add an entry to the relevant index above whenever a new note is added, in the same
change.

## Related, elsewhere in the repo

- [`docs/adr/`](../adr/) - the actual decisions made and why (more formal, less
  narrative than these notes).
- [`docs/runbooks/`](../runbooks/) - operational how-to for running what this project
  builds (start here to *do* something; come here in `docs/learning/` to
  *understand* it).
