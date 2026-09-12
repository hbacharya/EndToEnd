[← Back to runbook index](README.md)

# Runbook: QA Teardown

Destroys the entire QA environment - both Hyper-V VMs and everything on
them (k3s, ArgoCD, and everything ArgoCD manages). Use this to tear the
environment down for review, free up laptop resources, or clear state
before deliberately rebuilding from [`qa-terraform.md`](qa-terraform.md)
onward.

This runbook does not rebuild anything - see
[`qa-terraform.md`](qa-terraform.md), [`qa-k3s.md`](qa-k3s.md),
[`qa-argocd.md`](qa-argocd.md), and
[`qa-platform-ingress.md`](qa-platform-ingress.md) in order for that.

**Scope: QA only.** LIVE (AWS EKS) is provisioned/torn down on demand by
its own not-yet-written runbook - see
[`ai/deployment-standards.md`](../../ai/deployment-standards.md#environments).

## Prerequisites

- The `tf-hyperv` Windows account's password (from
  [`qa-terraform.md`](qa-terraform.md)'s prerequisites).

## Step 1: Destroy the VMs

From `infrastructure/terraform/environments/qa`, with credentials set for
the session:

```powershell
cd infrastructure\terraform\environments\qa
$env:TF_VAR_hyperv_user = "tf-hyperv"
$securePassword = Read-Host "tf-hyperv password" -AsSecureString
$env:TF_VAR_hyperv_password = [Runtime.InteropServices.Marshal]::PtrToStringAuto([Runtime.InteropServices.Marshal]::SecureStringToBSTR($securePassword))

terraform destroy
```

Type `yes` at the confirmation prompt to proceed. If you back out instead
(close the window, Ctrl+C, or answer anything other than `yes`), nothing
is destroyed - Terraform only computes the plan before that prompt and
hasn't called Hyper-V yet, so it's safe to walk away and re-run this
later with no cleanup needed.

This removes both VMs and their disks/seed ISOs. The shared golden image
is untouched (see step 2).

## Step 2 (optional): Wipe the golden image

Skip this to keep the cached golden image, so a future rebuild skips the
download/convert/resize step. Delete it only if you want no trace of the
current environment left at all:

```powershell
Remove-Item -Recurse -Force C:\HyperV\qa\golden
```

## Verifying it worked

Hyper-V Manager should no longer list `qa-control-plane` or `qa-worker`.

## Notes

- Nothing outside the two VMs is affected - the golden image (unless you
  deleted it in step 2), Terraform config, Ansible playbooks, Helm
  charts, and ArgoCD `Application` manifests are untouched and still
  ready to use for a future rebuild.
- Rebuilding later also requires re-registering ArgoCD's repo-access
  deploy key - destroying the VMs destroys the `repo-endtoend` Kubernetes
  Secret along with them, so it isn't a one-time-forever step. See
  [`qa-platform-ingress.md`](qa-platform-ingress.md#repository-access-one-time-per-cluster).
