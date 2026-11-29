[← Back to docs index](../../README.md)

# Troubleshooting

Symptom-first entries for problems actually hit while running this project -
"if you see X, here's what's really going on and how to fix it." Different
from a runbook's "known gotchas": these aren't expected to recur if you
follow the current runbooks as written, but they're worth a quick lookup if
something goes wrong that looks like one of these.

This folder is new and starts small - expand it as new issues come up,
rather than trying to front-load every possible failure.

## Index

| Symptom | Entry |
| --- | --- |
| VM's IP/hostname/SSH key never applied, long boot hangs | [`case-study-azure-datasource.md`](case-study-azure-datasource.md) - a cloud-init datasource restriction on the original base image |
| `terraform apply` fails with a `hyperv_iso_image` "already exists" error on retry | [`stale-hyperv-iso-image-temp-file.md`](stale-hyperv-iso-image-temp-file.md) - leftover debris from a previous failed create |
| A VM is stuck "Shutting down" and won't respond to `Remove-VM` | [`vm-stuck-after-host-sleep.md`](vm-stuck-after-host-sleep.md) - the host slept/shut down mid-`apply` |
| SSH refuses a key, or Ansible silently drops its config, read from `/mnt/c` | [`wsl2-mnt-c-world-writable.md`](wsl2-mnt-c-world-writable.md) - WSL2's default Windows-drive mount permissions |
| A `*.local` QA site that worked before now shows "Your connection is not private" | [`lab-ca-renewed-browser-warning.md`](lab-ca-renewed-browser-warning.md) - the lab CA was renewed with a new key |

Add a row here whenever a new entry is added, in the same change.
