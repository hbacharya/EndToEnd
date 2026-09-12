[← Back to troubleshooting index](README.md)

# VM stuck mid-provisioning after a host sleep/power event

**Symptom:** a VM shows as "Shutting down" indefinitely in Hyper-V Manager,
and even `Remove-VM -Force` refuses to touch it ("operation cannot be
performed while the object is in its current state").

**Cause:** `automatic_stop_action = "ShutDown"` triggers a graceful guest
shutdown whenever the *host* sleeps or shuts down - not something you want
firing in the middle of `terraform apply`/`destroy`. Disable sleep on the
laptop (Settings -> Power, or just stay plugged in with sleep set to Never)
for the duration of any `apply`/`destroy` run.

**Fix:** force the VM off first, then retry:
```powershell
Stop-VM -Name <vm-name> -TurnOff -Force
```
then re-run `terraform destroy`/`apply`.
