[← Back to learning index](../README.md)

# WSL2 concepts

Notes from setting up WSL2 as the Ansible control node.

---

## What it actually is

WSL2 (Windows Subsystem for Linux, version 2) runs a genuine Linux kernel
inside a small, lightweight Microsoft-managed VM, not a compatibility
shim translating Linux syscalls to Windows ones (that was WSL1's
approach). A **distro** is one independent Linux install running on that
shared kernel - its own root filesystem, package manager, users - and
several distros can be installed side by side without sharing state with
each other.

## Checking whether it's installed, and installing it if not present

```powershell
wsl --status
wsl -l -v
```
`--status` shows the WSL version in use and the default distro; `-l -v`
lists every installed distro and whether it's currently running. If
neither command works at all, or `--status` reports WSL1 instead of
WSL2, the underlying Windows feature itself isn't enabled yet:
```powershell
wsl --install
```
run from an **elevated** PowerShell. On a machine that's never used WSL2
before, this both enables the required Windows virtualization features
*and* installs a default Ubuntu distro - Windows may require a reboot to
finish enabling those features before the distro is actually usable.

## Installing/managing distros

```powershell
wsl --list --online          # see every distro available to install
wsl --install -d Ubuntu-24.04
wsl -d Ubuntu-24.04           # launch/switch to a specific distro
wsl --set-default Ubuntu-24.04
wsl --terminate Ubuntu-24.04  # stop just this one distro
wsl --shutdown                 # stop the whole WSL2 VM - every distro, at once
```
A distro doesn't start at boot and isn't always running just because it's
installed - it starts on first use (launching it, or a tool like Docker
Desktop reaching into it) and can idle out or be explicitly stopped,
exactly like any other installed-but-not-running application. Only actual
usage costs CPU/RAM; an idle, installed distro costs disk space alone.

## Bypassing the interactive first-run wizard (for scripting)

A freshly installed distro normally launches an interactive
username/password setup wizard on first run - which hangs forever in a
non-interactive context (no console to type into). `wsl --install -d
<distro> --no-launch` skips that auto-launch entirely. From there, since
the wizard never ran, the distro has no default user yet - operate
directly as root (which bypasses the wizard requirement outright) to
create one and set it as the default:
```powershell
wsl -d Ubuntu-24.04 --user root -- bash -c "useradd -m -s /bin/bash <user> && usermod -aG sudo <user> && echo '<user> ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/<user> && chmod 440 /etc/sudoers.d/<user>"
```
(Passwordless `sudo` here is a deliberate convenience for a personal,
local-only automation distro - not something to do on a shared or
network-exposed machine.)

## `/etc/wsl.conf`

Per-distro configuration, read by WSL2 (not by anything inside the distro
itself at boot the way `/etc/fstab` etc. are) each time that distro
starts:
```ini
[user]
default=<user>

[automount]
options = "metadata,umask=22,fmask=11"
```
`[user] default=` sets which Linux user a plain `wsl -d <distro>` logs in
as (without it, launches drop you in as root or whoever's the
image-default). `[automount]` controls how Windows drives get mounted
under `/mnt/*` - see the next section for why that matters. Changes here
only take effect after that distro restarts (`wsl --shutdown`, not just
closing a terminal window).

## `/mnt/c` mount permissions

By default, WSL2 mounts Windows drives (`/mnt/c`, etc.) with permissions
that look, from Linux's point of view, almost fully open - Linux's
`chmod` can't meaningfully restrict them, because the underlying
filesystem is NTFS, not a Linux filesystem with real POSIX permission
bits. The `[automount] options = "metadata,umask=22,fmask=11"` line in
`/etc/wsl.conf` (above) makes WSL2 enforce stricter, more normal-looking
permissions on that mount instead.

## Reusing an unlocked SSH key across separate `wsl` invocations

Each `wsl -d <distro> -- <command>` invocation from Windows is its own
fresh process, not a continuation of a previous shell. A plain
`ssh-agent -s` picks a random socket path and prints env vars for that one
shell to `eval` - invisible to the next, separate `wsl -d ...` call, so a
passphrase-protected key would otherwise need unlocking again every time.
Binding the agent to a **fixed** socket path instead fixes this:
```bash
ssh-agent -a ~/.ssh/agent.sock   # start once, unlock interactively (real passphrase prompt)
export SSH_AUTH_SOCK=~/.ssh/agent.sock   # in every later invocation, even separate ones
```
Any later command that exports that same `SSH_AUTH_SOCK` reconnects to
the already-unlocked agent - no passphrase needed again - until
`wsl --shutdown` or a reboot kills the agent process itself.
