[← Back to troubleshooting index](README.md)

# WSL2's `/mnt/c` mounts as effectively world-writable by default

**Symptoms** (two unrelated-looking failures, same root cause):
1. SSH refuses to use a private key read directly from `/mnt/c`,
   complaining its permissions are too open.
2. Ansible silently fails to load `ansible.cfg` from a directory under
   `/mnt/c` - no error, just a warning, with inventory/user/key settings
   quietly not applying.

**Cause:** by default, WSL2 mounts Windows drives (`/mnt/c`, etc.) with
permissions that look, from Linux's point of view, almost fully open -
Linux's `chmod` can't meaningfully restrict them, because the underlying
filesystem is NTFS, not a Linux filesystem with real POSIX permission
bits. SSH refuses a private key with too-open permissions wherever it's
read from; Ansible refuses to load a config file sitting in a directory it
considers world-writable, as a precaution against a planted malicious
config.

**Fix:** tell WSL2's mount to respect stricter permissions in the first
place, in `/etc/wsl.conf`:
```ini
[automount]
options = "metadata,umask=22,fmask=11"
```
Then `wsl --shutdown` and relaunch the distro to apply it. (For the SSH
key specifically, copying it into the distro's own native filesystem, e.g.
`~/.ssh/`, and `chmod 600` there also works, since real permission bits
apply outside `/mnt/c`.)
