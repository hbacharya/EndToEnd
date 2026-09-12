[← Back to cheatsheets index](README.md)

# Useful Linux commands

Commands actually used while building this project so far - a running
reference, not a complete Linux tutorial. Every entry has a real,
copy-pasteable example from this project, not just a syntax template. Add
to this as new commands come up in future sessions rather than trying to
be exhaustive now. See [`docs/learning/concepts/`](../learning/concepts/)
for the *why* behind any of these; this file is just quick lookup for the
*what*.

---

## SSH & keys

- Run one command on a remote host over SSH:
  ```bash
  ssh ubuntu@192.168.1.201 'sudo k3s kubectl get nodes'
  ```
- Auto-accept a new host key non-interactively (no prompt) and fail fast
  instead of hanging if the host is unreachable:
  ```bash
  ssh -o StrictHostKeyChecking=accept-new -o ConnectTimeout=5 ubuntu@192.168.1.201 'hostname'
  ```
- Check whether a private key needs a passphrase, non-interactively -
  fails cleanly ("incorrect passphrase") instead of hanging on a prompt:
  ```bash
  ssh-keygen -y -f ~/.ssh/id_rsa -P ''
  ```
- Start an `ssh-agent` bound to a specific (not random) socket path, so a
  *separate* later process can reconnect to it via `SSH_AUTH_SOCK`:
  ```bash
  rm -f ~/.ssh/agent.sock
  ssh-agent -a ~/.ssh/agent.sock >/dev/null
  ```
- Unlock a key into the running agent (prompts for its passphrase), then
  confirm it's loaded:
  ```bash
  ssh-add ~/.ssh/id_rsa
  ssh-add -l
  ```
- Point the current shell at an already-running agent:
  ```bash
  export SSH_AUTH_SOCK=~/.ssh/agent.sock
  ```

## Users & permissions

- Create a user with a home directory and bash as its shell, add it to
  `sudo`, and grant passwordless `sudo` via its own file under
  `sudoers.d` (never edit `/etc/sudoers` directly):
  ```bash
  useradd -m -s /bin/bash hbach
  usermod -aG sudo hbach
  echo 'hbach ALL=(ALL) NOPASSWD:ALL' > /etc/sudoers.d/hbach
  chmod 440 /etc/sudoers.d/hbach
  ```
- Common permission patterns - `700` (owner-only rwx, for `~/.ssh`),
  `600` (owner-only rw, private keys), `644` (owner rw + everyone read,
  public keys/config):
  ```bash
  chmod 700 ~/.ssh
  chmod 600 ~/.ssh/id_rsa
  chmod 644 ~/.ssh/id_rsa.pub
  ```

## Packages (Debian/Ubuntu, `apt`)

- Refresh the package index, then install non-interactively (`-y` skips
  the confirmation prompt):
  ```bash
  sudo apt-get update
  sudo apt-get install -y ansible openssh-client
  ```
- Upgrade already-installed packages to their latest available version:
  ```bash
  sudo apt-get upgrade -y
  ```

## Files & inspection

- Create a directory (and any missing parent directories) without
  erroring if it already exists:
  ```bash
  mkdir -p ~/.ssh
  ```
- Copy a file; a trailing `*` copies every file matching that glob:
  ```bash
  cp /mnt/c/Users/hbach/.ssh/id_rsa* ~/.ssh/
  ```
- Write stdin to a file (overwriting it) - pair with a piped-in
  PowerShell here-string to write multi-line config non-interactively
  from outside the target shell entirely:
  ```powershell
  $wslConfContent = @'
  [user]
  default=hbach

  [automount]
  options = "metadata,umask=22,fmask=11"
  '@
  $wslConfContent | wsl -d Ubuntu-24.04 --user root -- bash -c "cat > /etc/wsl.conf"
  ```
- Check whether a file exists (here, as a guard before an install step):
  ```bash
  stat /usr/local/bin/k3s
  ```

## Networking

- Basic reachability check:
  ```powershell
  ping -n 2 192.168.1.201    # Windows; use `ping -c 2 <host>` on Linux
  ```
- The common "pipe an install script straight into a shell" pattern
  (`-s` silent, `-f` fail on HTTP errors, `-L` follow redirects) - used by
  both k3s's and Helm's official installers:
  ```bash
  curl -sfL https://get.k3s.io | sh -
  ```

## Processes & services (`systemd`)

- Check whether a service is running/enabled, or enable it to start on
  boot *and* start it immediately:
  ```bash
  systemctl status k3s
  systemctl enable --now chrony
  ```
