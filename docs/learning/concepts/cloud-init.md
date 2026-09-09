# cloud-init concepts

Notes from building the QA k3s VMs - see
[`case-study-azure-datasource.md`](case-study-azure-datasource.md) for a real bug this
surfaced (worth reading once you understand the basics below), and
[`docs/runbooks/qa-terraform.md`](../../runbooks/qa-terraform.md) for the operational how-to.

---

Cloud images ship as an already-fully-installed OS with no configuration
applied yet - no hostname, no user account, no network setup. **cloud-init**
is the program that runs once on first boot and applies that configuration,
reading it from wherever the hosting platform provides it.

On AWS/Azure/GCP, that "wherever" is a network metadata service the VM can
query. **Hyper-V has no such service.** So we use cloud-init's **NoCloud**
datasource instead: cloud-init looks for an attached volume (any block
device - we use a virtual DVD/ISO) labeled `CIDATA`, and reads its
configuration straight from files on it. That's the whole reason
`hyperv_iso_image` and the seed ISO exist in our Terraform module - it's
just a delivery mechanism for these three files:

- **`meta-data`** - bare minimum identity: `instance-id` (if this changes
  between boots, cloud-init treats it as a new instance and reruns
  everything) and `local-hostname`.
- **`user-data`** - the actual configuration: hostname, the user account to
  create, its SSH key, disabling password login, and `growpart` (expand the
  root filesystem to fill whatever disk size it's actually given - this is
  why we don't need to worry about the golden image's original small size,
  cloud-init grows it out to our target automatically).
- **`network-config`** - static networking (our IP/gateway/DNS), since we
  explicitly don't want DHCP.

Cloud-init only does this **once**, on the very first boot (tracked via that
`instance-id`) - it's not a config-management tool that keeps re-applying
settings like Ansible does. That's Ansible's job for everything after this
point.

## Which datasource actually gets used isn't automatic

cloud-init doesn't necessarily probe every possible datasource on every
boot - many cloud images ship with `/etc/cloud/cloud.cfg.d/*.cfg` files
restricting `datasource_list` to just the one datasource that platform's
image is built for, to boot faster on the real thing. If your image is
tuned for a different platform than the one it's actually running on, its
datasource restriction can silently block the datasource you actually need
(including NoCloud) - see the case study for exactly this happening to us,
and how it was diagnosed and fixed.
