[← Back to runbook index](README.md)

# Runbook: QA Ansible Control Node Setup

Sets up the Ansible control node itself - the one-time environment prep
and per-session unlock needed before running *any* Ansible playbook
against the QA VMs. This is the shared prerequisite for both
[`qa-k3s.md`](qa-k3s.md) (bootstrapping the k3s cluster) and
[`qa-argocd.md`](qa-argocd.md) (installing ArgoCD onto it) - neither of
those runbooks repeats this setup, both assume it's done.

**Scope: QA only.** LIVE (AWS EKS) never runs Ansible at all - EKS manages
its own nodes, and ArgoCD there gets bootstrapped by Terraform instead.
See [`ai/deployment-standards.md`](../../ai/deployment-standards.md#tooling-boundaries)'s
"Tooling Boundaries" section.

## Prerequisites (one-time)

1. **Ubuntu 24.04 LTS on WSL2**, used as the Ansible control node - Ansible
   doesn't run natively on Windows. Installed via:
   ```powershell
   wsl --install -d Ubuntu-24.04 --no-launch
   ```
   `--no-launch` skips the interactive first-run setup wizard, which needs a
   live console. Note: this machine already had WSL2's underlying Windows
   feature enabled (Docker Desktop turns it on when installed), so this
   command only had to fetch and register the *distro* itself here - that's
   what was actually exercised this session. On a machine that has never
   used WSL2 before, `wsl --install` should still handle enabling that
   Windows feature too, but may require a one-time reboot to finish before
   the distro is usable - untested in this project, worth expecting.
   Instead of the interactive wizard, a regular non-root user is created
   directly as root (bypasses the wizard entirely) and set as the default
   login:
   ```powershell
   wsl -d Ubuntu-24.04 --user root -- bash -c "useradd -m -s /bin/bash <user> && usermod -aG sudo <user> && echo '<user> ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/<user> && chmod 440 /etc/sudoers.d/<user>"
   ```
   Then set `[user]` `default=<user>` in `/etc/wsl.conf` (see step 2 - both
   settings live in the same file) and `wsl --shutdown` to apply.

2. **WSL2 mount options for `/mnt/c`** - required, or Ansible silently
   refuses to load `ansible.cfg` (see "Known gotchas"). `/etc/wsl.conf`:
   ```ini
   [user]
   default=<user>

   [automount]
   options = "metadata,umask=22,fmask=11"
   ```
   Apply with `wsl --shutdown` (kills *all* WSL2 distros, including Docker
   Desktop's - it restarts its own backend automatically, no data loss).

3. **Ansible + SSH client** inside the distro:
   ```bash
   sudo apt-get update && sudo apt-get install -y ansible openssh-client
   ```

4. **The SSH key** Terraform's cloud-init already trusts, copied into the
   distro's own native filesystem (not accessed via `/mnt/c` - see
   [`docs/learning/concepts/wsl2.md`](../learning/concepts/wsl2.md) for why
   keys need this) with locked-down permissions:
   ```bash
   mkdir -p ~/.ssh && cp /mnt/c/Users/<you>/.ssh/id_rsa* ~/.ssh/ && chmod 700 ~/.ssh && chmod 600 ~/.ssh/id_rsa && chmod 644 ~/.ssh/id_rsa.pub
   ```
   (`<you>` = your Windows username, e.g. the folder under `C:\Users`.
   `<user>` above = whatever Linux username you choose for this distro -
   doesn't need to match anything else.)

## Every session: unlock the SSH key

The key is passphrase-protected (deliberately reused from Phase 1 rather
than adding a second, passphrase-less automation key). Ansible can't supply
a passphrase non-interactively, so unlock it once per WSL2 session via
`ssh-agent` bound to a **fixed** socket path:

```bash
rm -f ~/.ssh/agent.sock
ssh-agent -a ~/.ssh/agent.sock >/dev/null
SSH_AUTH_SOCK=~/.ssh/agent.sock ssh-add ~/.ssh/id_rsa
```

Enter the passphrase when prompted. The agent then runs in the background -
reusable from any separate `wsl -d Ubuntu-24.04 -- ...` invocation, not just
the one that started it - until `wsl --shutdown` or a reboot.

**Every subsequent `ansible`/`ansible-playbook`/`ssh` command in that
session needs `SSH_AUTH_SOCK=~/.ssh/agent.sock` exported first.**

## Standard entry point for any playbook

Every session, from any of the QA Ansible runbooks, starts the same way:

```bash
wsl -d Ubuntu-24.04
export SSH_AUTH_SOCK=~/.ssh/agent.sock
cd /mnt/c/Hardik/Learn/EndToEnd/infrastructure/ansible

ansible all -m ping   # connectivity check - confirms the setup above actually works
```
Config lives in `infrastructure/ansible`, reachable at
`/mnt/c/Hardik/Learn/EndToEnd/infrastructure/ansible` from inside WSL2
(same files as on the Windows side, no copying/syncing). From here, which
playbook to run next depends on what you're doing - see
[`qa-k3s.md`](qa-k3s.md) or [`qa-argocd.md`](qa-argocd.md).

## Design decisions

- [`docs/adr/ADR-006-ansible-control-node-and-helm-kubectl-placement.md`](../adr/ADR-006-ansible-control-node-and-helm-kubectl-placement.md) -
  WSL2 Ubuntu as the Ansible control node (not Debian, not a Docker
  container, not the cluster nodes themselves).
- [`docs/adr/ADR-007-ansible-ssh-auth-via-agent.md`](../adr/ADR-007-ansible-ssh-auth-via-agent.md) -
  `ssh-agent`, reusing the existing key, instead of a second dedicated one.

## Known gotchas hit while building this

- **WSL2's first-run setup wizard needs a live console.** `wsl --install -d
  <distro>` normally auto-launches an interactive username/password prompt
  on first run, which can't be scripted. Worked around with `--no-launch`,
  then operating as `--user root` directly (which bypasses the wizard
  entirely) to create a regular user and set it as the default via
  `/etc/wsl.conf`.
- **`/mnt/c` mounts as effectively world-writable by default**, which
  breaks two unrelated things: (1) SSH refuses a private key with too-open
  permissions when accessed there directly - fixed by copying keys into the
  distro's own native filesystem (see prerequisite 4); (2) Ansible refuses
  to load an `ansible.cfg` sitting in a directory it considers
  world-writable, silently falling back to no config at all (inventory,
  user, and key settings all quietly stop applying, with only a warning,
  not an error). Both trace to the same root cause and the same fix: add
  `metadata,umask=22,fmask=11` under `[automount]` in `/etc/wsl.conf`, then
  `wsl --shutdown` to remount.
- **A passphrase-protected SSH key hangs Ansible/SSH silently** in a
  non-interactive context - no error, just blocks forever waiting on a
  passphrase prompt that never arrives. `ssh-agent -a <fixed-path>` solves
  this: unlock once interactively, then any later process (even from a
  separate `wsl -d ...` invocation) can reuse the running agent by
  exporting that same `SSH_AUTH_SOCK` path, with no passphrase needed again
  for the rest of that WSL2 session.
- **Ansible's `command` module strips quote characters during its own
  argument parsing** (it tokenizes the command string with `shlex`, the
  same way a shell would) - a jsonpath filter like `@.type=='Ready'`
  silently loses its quotes this way and breaks. A general Ansible
  authoring lesson, not specific to any one playbook - prefer a module or
  primitive (e.g. `kubectl wait`) that doesn't need hand-rolled quoting in
  the first place over working around this.
