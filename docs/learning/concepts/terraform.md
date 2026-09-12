[← Back to learning index](../README.md)

# Terraform concepts

Notes from building `infrastructure/terraform/environments/qa` (the QA k3s
VMs - see [`ai/deployment-standards.md`](../../../ai/deployment-standards.md) for where this fits in the bigger
picture, and [`docs/runbooks/qa-terraform.md`](../../runbooks/qa-terraform.md) for the operational how-to).

---

## The building blocks, mapped to our files

Terraform is **declarative**: `.tf` files describe the end state you want,
not a sequence of steps. Terraform figures out what needs to happen to get
from "what exists now" to "what you described."

**Provider** - a plugin that knows how to talk to one API, whether that's a
cloud platform (`hashicorp/aws`, `hashicorp/azurerm`) or a narrower local
integration like ours. `terraform init` downloads it; a `provider` block
configures one instance of it with real connection details, e.g.
`taliesins/hyperv`, which talks to our Hyper-V host over WinRM:
```hcl
provider "hyperv" {
  host     = var.hyperv_host
  user     = var.hyperv_user
  password = var.hyperv_password
}
```
We need this specific one because Terraform has no first-party Hyper-V
support the way it does for AWS/Azure - a community provider fills that gap.

**Resource** - a real thing Terraform creates and tracks, with a type and a
local name forming its *address*, e.g. `hyperv_machine_instance.vm`.
```hcl
resource "hyperv_machine_instance" "vm" {
  name       = var.name
  generation = 1
  path       = var.vm_root_directory
}
```
Applying this creates an actual Hyper-V VM on the host, not just a
description of one - and unlike a data source, Terraform owns its full
lifecycle: create, update in place where possible, and destroy it on
`terraform destroy`.

**Data source** (`data "..." "..."`) - a read-only lookup: it computes or
fetches something without creating any Terraform-tracked infrastructure.
```hcl
data "archive_file" "cloud_init_seed" {
  type        = "zip"
  source_dir  = local.cloud_init_dir
  output_path = "${local.cloud_init_dir}.zip"
}
```
This zips a directory and writes a real `.zip` file to `output_path` on
disk - no cloud/VM resource is created, but it's not purely in-memory
either. Used in `modules/hyperv-vm/main.tf` to package the three cloud-init
files (`user-data`/`meta-data`/`network-config`) into one zip, because the
next step - building the seed ISO - needs a single zip file as input, not
three loose files.

**Module** - reusable and parameterized, callable multiple times with
different inputs - a bundle of resources with defined inputs
(`variables.tf`) and outputs (`outputs.tf`).
```hcl
module "worker" {
  source = "../../modules/hyperv-vm"

  name         = "qa-worker"
  vcpu_count   = var.worker_vcpu
  memory_bytes = var.worker_memory_gb * 1024 * 1024 * 1024
}
```
`worker` here is a name we chose for this specific module call - Terraform
doesn't derive it from anything. It's unrelated to both `source` (which
module to use) and `name = "qa-worker"` (the real VM's name) just below it,
even though all three happen to look similar in this example.

`modules/hyperv-vm` is one module; `environments/qa/main.tf` calls it twice
with different inputs (`module "control_plane"`, `module "worker"`), which is
why adding a third node later is just one more module block, not new code.
Each call gets its own independent copy of every resource inside the
module, with the module name prefixed onto the address - e.g.
`module.worker.hyperv_machine_instance.vm` - which is why error/plan output
showed two of everything, once per module instantiation.

**Variable** - an external input to a module, supplied by whoever calls it
(a CLI flag, a `TF_VAR_x` environment variable, a `.tfvars` file, or a
default in the block itself).
```hcl
variable "hyperv_user" {
  description = "Local Windows administrator account used to authenticate WinRM calls to the Hyper-V host. Never hardcode this - pass via the TF_VAR_hyperv_user environment variable or a git-ignored terraform.tfvars."
  type        = string
}
```
No `default` here means this one's required - Terraform refuses to
`plan`/`apply` until it's supplied. That's deliberate: it's a credential,
so it has to come from outside the file rather than being hardcoded.

**Local** - an internal, named expression computed within a file, purely to
avoid repeating yourself. Nobody outside the file can set or override it.
```hcl
locals {
  golden_image_dir  = "${var.vm_storage_root}/golden"
  golden_image_path = "${local.golden_image_dir}/ubuntu-24.04-golden.vhdx"
}
```
`golden_image_path` is referenced from several places in `golden-image.tf`
instead of retyping that path string each time - and note it's built from
`var.vm_storage_root`, so a local can freely combine variables with other
locals.

**Variable vs. local, in short:** if the value needs to come from outside
the file (a credential, a per-environment setting), it's a variable; if
it's just a derived or reused expression internal to the file, it's a
local.

**Output** - a named value a module exposes to whatever calls it - the
counterpart to a Variable, which is an input.
```hcl
# modules/hyperv-vm/outputs.tf
output "ip_address" {
  value = var.static_ip_address
}
```
Outputs chain: from the root module, this becomes `module.worker.ip_address`,
which `environments/qa/outputs.tf` simply re-exposes one level up as its own
output:
```hcl
# environments/qa/outputs.tf
output "worker_ip" {
  value = module.worker.ip_address
}
```
A root module's output can just forward a child module's output further up,
without doing anything to it.

**Template** (`templatefile()` + a `.tftpl` file) - keeps a large config file
readable as its own file, with placeholders filled in, instead of building
it via string concatenation inside HCL.
```hcl
# modules/hyperv-vm/main.tf
content = templatefile("${path.module}/templates/user-data.yaml.tftpl", {
  hostname       = var.hostname
  ssh_username   = var.ssh_username
  ssh_public_key = var.ssh_public_key
})
```
```yaml
# modules/hyperv-vm/templates/user-data.yaml.tftpl
hostname: ${hostname}
users:
  - name: ${ssh_username}
    ssh_authorized_keys:
      - ${ssh_public_key}
```
`templatefile()` reads the `.tftpl` file and substitutes its `${...}`
placeholders with the values passed as its second argument. Used for all
three cloud-init files (`user-data`, `meta-data`, `network-config`).

**Provisioner** - a way to run your own script when a resource is created or
destroyed, for cases no built-in resource type can handle. Terraform's own
philosophy treats this as a last resort, because Terraform can't reason
about *what* the script does, only that it ran.
```hcl
resource "null_resource" "disk" {
  triggers = {
    disk_path   = local.disk_path
    parent_path = var.parent_vhd_path
  }

  provisioner "local-exec" {
    interpreter = ["PowerShell", "-NoProfile", "-Command"]
    command     = "New-VHD -Path ${local.disk_path} -ParentPath ${var.parent_vhd_path} -Differencing"
  }
}
```
`triggers` tells Terraform to treat this resource as changed - and re-run
its provisioner - whenever any of these values change; a `null_resource`
has nothing of its own to compare against otherwise. We used `local-exec`
here and in `null_resource.golden_image` because no
Terraform resource type could drive what we needed - building a
differencing disk and running the golden-image download/convert pipeline
aren't things any `hyperv_*`/`archive`/`local` resource does. Worth knowing
as a deliberate tradeoff, not a default tool to reach for.

**Dependencies** - Terraform normally infers ordering automatically when one
resource references another's attribute:
```hcl
dvd_drives {
  path = hyperv_iso_image.cloud_init_seed.destination_iso_file_path
}
```
Referencing `hyperv_iso_image.cloud_init_seed`'s own attribute here is
enough - Terraform knows to build that ISO before this VM.

It **cannot** infer a dependency through a plain string value, though. Our
VM disks reference the golden image only as a string path
(`var.parent_vhd_path`), so an explicit dependency is needed instead:
```hcl
module "worker" {
  source          = "../../modules/hyperv-vm"
  parent_vhd_path = local.golden_image_path
  depends_on      = [null_resource.golden_image]
}
```
Without that `depends_on`, Terraform might try to build a VM disk before the
golden image download/conversion finished, since a plain string gives it no
attribute to trace back to. Same reasoning applies inside the module, for
`null_resource.disk`.

### Typical file organization

Terraform doesn't require any particular file layout - it reads every `.tf`
file in a directory together, as if they were one file. But a conventional
split makes a project easier to navigate, and a **module** (a reusable,
callable subdirectory) follows the exact same split internally:
```
main.tf            <- calls module "..." { source = "./modules/<module-name>" }
variables.tf       <- this config's own input variables
outputs.tf         <- this config's own outputs
modules/           <- reusable modules live here
  <module-name>/
    main.tf        <- the actual resources this module creates
    variables.tf   <- this module's inputs
    outputs.tf     <- this module's outputs
```

## State

Terraform records what it created in a **state file**
(`environments/qa/terraform.tfstate`, local in our case - no remote backend
configured). It's created on the first `terraform apply` and updated on
every `apply` after that. This is how it knows, on the next `plan`, what
already exists vs. what needs to change. Two things worth remembering:

- It's gitignored, and must stay that way.
- It contains **all resource attribute values in plaintext, including
  secrets** - marking `hyperv_password` as `sensitive = true` only hides it
  from CLI output, it does not encrypt or omit it from the state file.

Good practice beyond solo/local use is to store state in a remote backend
(e.g. S3, Azure Blob, Terraform Cloud) instead of on disk - it enables
locking (stops two people running `apply` at the same time from corrupting
it), gives a team shared access to the same state, and survives a lost
laptop. This project keeps state local since it's single-developer and
QA-only.

## Workspace

A way to reuse the same `.tf` config across multiple independent state
files (e.g. `staging`, `prod`) - switch with `terraform workspace select
<name>`, and reference the active one in config via `terraform.workspace`,
often to pick different variable values per environment. Not used in this
project: QA and LIVE are kept as fully separate root configs
(`environments/qa`, `environments/live`) instead, since their underlying
infrastructure differs too much (Hyper-V vs. AWS) for one shared config to
make sense.

## Command lifecycle

Run from the root config's own directory (e.g.
`infrastructure/terraform/environments/qa`) - never from inside a module:

- `fmt` - rewrites `.tf` files into canonical style (indentation/alignment) -
  can be run anytime, not part of the sequence below
- `init` - download providers/modules
- `validate` - syntax/types only, no network
- `plan` - refreshes state against reality, prints a diff, changes nothing
- `apply` - executes the diff, updates state
- `destroy` - reverse of apply

On retry after a partial failure, `apply` resumes at the **resource**
level, not a blind restart: anything already recorded in state (from this
run or an earlier one) is left untouched if unchanged; only resources that
never successfully completed get attempted again.

## Idempotency

A core IaC property: running `terraform apply` twice in a row with no
config changes should be a no-op the second time. Terraform's built-in
resources have this property natively, but a `local-exec` provisioner
script doesn't get it for free - Terraform can't verify what the script
does, so the script itself has to check whether its work is already done
before repeating it.
