[← Back to troubleshooting index](README.md)

# Stale `hyperv_iso_image` temp file after a failed create

**Symptom:** `terraform apply` fails on a `hyperv_iso_image` resource,
complaining a file "already exists" and asking for a `terraform import`.

**Cause:** this resource stages the cloud-init zip to `$env:TEMP\<name>.zip`
as an internal step - but that step runs over WinRM authenticated as
`hyperv_user` (`tf-hyperv`), so `$env:TEMP` resolves to *that* account's own
profile (`C:\Users\tf-hyperv\AppData\Local\Temp\`), not the profile of
whoever is running `terraform apply`. If a create fails right after that
staging step, the leftover file isn't a real Terraform-tracked resource,
just debris - `terraform import` is not the fix.

**Fix:** clean it up from an elevated PowerShell session (elevation is
needed to browse another account's profile):
```powershell
Get-ChildItem -Path "C:\Users\*\AppData\Local\Temp\qa-*.zip" -Force -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
```
