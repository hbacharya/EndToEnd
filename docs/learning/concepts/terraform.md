# Terraform concepts

Notes from building `infrastructure/terraform/environments/qa` (the QA k3s
VMs - see [`ai/deployment-standards.md`](../../../ai/deployment-standards.md) for where this fits in the bigger
picture, and [`docs/runbooks/qa-terraform.md`](../../runbooks/qa-terraform.md) for the operational how-to).

---

## The building blocks, mapped to our files

Terraform is **declarative**: `.tf` files describe the end state you want,
not a sequence of steps. Terraform figures out what needs to happen to get
from "what exists now" to "what you described."

**Provider** - a plugin that knows how to talk to one API. We use four,
declared in `environments/qa/versions.tf`:
- `taliesins/hyperv` - talks to the Hyper-V host over WinRM
- `hashicorp/archive` - zips files
- `hashicorp/local` - writes local files
- `hashicorp/null` - lets us run an arbitrary script as a pseudo-resource

**Resource** - a real thing Terraform creates and tracks, with a type and a
local name forming its *address*, e.g. `hyperv_machine_instance.vm`. When a
module creates one, the address gets prefixed with the module call, e.g.
`module.worker.hyperv_machine_instance.vm` - that's why error/plan output
showed two of everything, once per module instantiation.

**Data source** (`data "..." "..."`) - read-only, computes or fetches
something without creating infrastructure. `data.archive_file.cloud_init_seed`
in the module just zips a directory and hashes it; nothing is "created" in
the destructive sense.

**Module** - a reusable bundle of resources with defined inputs
(`variables.tf`) and outputs (`outputs.tf`). `modules/hyperv-vm` is one
module; `environments/qa/main.tf` calls it twice with different inputs
(`module "control_plane"`, `module "worker"`). This is also why adding a
third node later is just one more module block, not new code.

**Variables vs. locals** - `variable` blocks are external inputs; `local`
values are internal, named expressions for reuse within a file so you don't
repeat yourself. E.g. `locals { golden_image_path = "..." }` in
`golden-image.tf` gets referenced from several places instead of retyping
the path string each time.

**Provisioner** - an escape hatch to run an arbitrary script tied to a
resource's create/destroy lifecycle. Terraform's own philosophy treats this
as a last resort, because Terraform can't reason about *what* the script
does, only that it ran. We used one anyway (`local-exec` in
`null_resource.golden_image`, and for the per-VM differencing disk) because
no Terraform resource type could drive what we needed. Worth knowing as a
deliberate tradeoff, not a default tool to reach for.

**Dependencies** - Terraform normally infers ordering automatically when one
resource references another's attribute (e.g. `hyperv_iso_image.cloud_init_seed.destination_iso_file_path`
used in `hyperv_machine_instance`). It **cannot** infer a dependency through
a plain string value. Our VM disks reference the golden image only as a
string path (`var.parent_vhd_path`), so we had to add an explicit
`depends_on = [null_resource.golden_image]` on each module call in
`environments/qa/main.tf` - otherwise Terraform might try to build a VM disk
before the golden image download/conversion finished. Same reasoning inside
the module for `null_resource.disk`.

### File-by-file map

```
environments/qa/
  versions.tf     - required_providers + the hyperv provider block (host/port/auth)
  variables.tf    - every input, with defaults matching our locked-in sizing
  golden-image.tf - the shared base-disk build pipeline (null_resource + local-exec)
  main.tf         - two module "hyperv-vm" calls, one per VM
  outputs.tf      - control_plane_ip / worker_ip
  terraform.tfvars.example - template for credentials (never the real file)

modules/hyperv-vm/
  versions.tf   - the module's OWN required_providers (see gotcha below)
  variables.tf  - this VM's inputs (name, sizing, IP, ssh key, ...)
  main.tf       - the actual resources: cloud-init files -> zip -> seed ISO,
                  differencing disk, hyperv_machine_instance
  outputs.tf    - name, ip_address
  templates/    - the three cloud-init files, as Terraform templates (.tftpl)
```

**Gotcha worth remembering:** a child module that uses a provider's
resources needs its *own* `required_providers` block declaring that
provider's source address. Without it, Terraform assumes the default
`hashicorp/<name>` registry namespace and fails to resolve `hyperv_*`
resources to the real `taliesins/hyperv` provider - it doesn't inherit the
root module's provider source mapping automatically.

## State

Terraform records what it created in a **state file**
(`environments/qa/terraform.tfstate`, local in our case - no remote backend
configured). This is how it knows, on the next `plan`, what already exists
vs. what needs to change. Two things worth remembering:

- It's gitignored, and must stay that way.
- It contains **all resource attribute values in plaintext, including
  secrets** - marking `hyperv_password` as `sensitive = true` only hides it
  from CLI output, it does not encrypt or omit it from the state file.

A resource is only recorded in state once its Create step **fully
succeeds** - a failure partway through leaves Terraform with no record of
it at all, even if the real-world object (a VM, a file) partially got
created. That's why a partial failure can leave orphaned artifacts (a VM
object, a staged temp file) that Terraform doesn't know to clean up on
retry - it isn't "resuming," it just re-attempts a `create` for anything
missing from state, which can collide with leftover real-world debris.

## Command lifecycle

`init` (download providers/modules) -> `validate` (syntax/types only, no
network) -> `plan` (refreshes state against reality, prints a diff, changes
nothing) -> `apply` (executes the diff, updates state) -> `destroy` (reverse
of apply).

On retry after a partial failure, `apply` resumes at the **resource**
level, not a blind restart: anything already recorded in state (from this
run or an earlier one) is left untouched if unchanged; only resources that
never successfully completed get attempted again.

## Idempotency

A core IaC property: running `terraform apply` twice in a row with no
config changes should be a no-op the second time. Our config mostly has
this property natively (differencing disks, cloud-init) - the one
deliberate exception is any `local-exec` provisioner script, which
Terraform can't verify the idempotency of on its own. We made ours
idempotent *manually*, and resumable at each individual step (skip the
download if the file's already there, skip conversion if already done, and
so on) rather than just an all-or-nothing "does the final file exist"
check - worth doing for any script step that's slow or network-dependent,
so a failure partway through doesn't cost a full re-run from scratch.

## Provider docs vs. real behavior

Two real examples we hit: `hyperv_iso_image`'s `iso_media_type` rejecting a
value that looked valid from the docs (simple doc drift), and `hyperv_vhd`
for a differencing disk being outright contradictory - omitting `size`
failed at *apply* time ("Vhd Size must be specified"), but setting it
failed at *plan* time instead ("size: conflicts with parent_path" - an
actual schema-level `ConflictsWith`). No combination of arguments could
satisfy both, because the schema and the runtime script genuinely
disagreed with each other. `terraform validate` only checks against the
documented schema, so neither of these surfaced until `apply` actually ran.
The fix wasn't a different argument - it was recognizing the resource
itself couldn't do what we needed, and going around it with `local-exec` +
a native PowerShell cmdlet instead. Worth remembering generally: `validate`
passing is a syntax/type guarantee, not a "this will definitely work"
guarantee - community providers especially can have real, not just
cosmetic, gaps between their docs/schema and what they actually do.
