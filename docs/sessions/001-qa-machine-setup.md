# Session 001: QA Machine Setup

| Date | Tool |
| :--- | :--- |
| 2026-09-09 | Claude Code |

**Goal:** Provision the QA k3s cluster's VMs (control-plane + worker) via
Terraform against local Hyper-V - Phase 1 of [`ai/deployment-standards.md`](../../ai/deployment-standards.md).

## Outcome

Both VMs provisioned and verified end-to-end: correct static IPs, cloud-init
applied hostname/user/SSH key correctly, SSH login confirmed on both.
Terraform config lives in `infrastructure/terraform/environments/qa` +
`infrastructure/terraform/modules/hyperv-vm`, fully reproducible via
`terraform apply` per [`docs/runbooks/qa-terraform.md`](../runbooks/qa-terraform.md).

## Key decisions

- Topology: 1 control-plane + 1 worker, both Generation 1 Hyper-V VMs.
- Sizing: control-plane 2 vCPU / 3GB, worker 2 vCPU / 6GB (see follow-ups -
  reduced from an original 4GB/8GB target during debugging).
- Per-VM disks are Hyper-V differencing VHDXs off one shared "golden" image,
  not full copies - the laptop's disk space is the binding constraint.
- k3s (not kubeadm) - confirmed appropriate even accounting for a future HA
  growth path (k3s supports multi-server HA natively; the switch to
  kubeadm-style ops was considered and set aside, not ruled out forever).
- Golden image built from Ubuntu's generic cloud image + `qemu-img`, not the
  Azure-flavored VHD → [`docs/adr/ADR-002-qa-golden-image-source.md`](../adr/ADR-002-qa-golden-image-source.md).
- Hyper-V provider talks WinRM over HTTP/5985 + NTLM (loopback-only,
  deliberate tradeoff - see [`docs/learning/concepts/hyperv.md`](../learning/concepts/hyperv.md)).
- A dedicated local Windows account (`tf-hyperv`) authenticates Terraform,
  not the personal/Microsoft-linked login.
- Reused the existing SSH keypair rather than generating a new one.

## Follow-ups (see [`docs/roadmap/backlog.md`](../roadmap/backlog.md) for the full list)

- Phase 2: Ansible - k3s install on both nodes, then ArgoCD bootstrap.
- Revisit control-plane/worker memory (currently 3GB/6GB, reduced for a
  faster debug loop) - consider raising back toward 4GB/8GB once there's
  more confirmed host RAM headroom.
- Periodic golden-image refresh and dependency-version currency (both
  already tracked in the backlog's "Dependency & version currency" group).

## Notable learnings (see [`docs/learning/`](../learning/) for full detail)

- The session's central bug and how it was diagnosed/fixed:
  [`concepts/case-study-azure-datasource.md`](../learning/concepts/case-study-azure-datasource.md).
- Terraform, Hyper-V, and cloud-init fundamentals, mapped onto this
  project's actual files: [`concepts/terraform.md`](../learning/concepts/terraform.md),
  [`hyperv.md`](../learning/concepts/hyperv.md),
  [`cloud-init.md`](../learning/concepts/cloud-init.md).
- Windows-side tooling for VM disk images (7-Zip, WSL2, `qemu-img`):
  [`concepts/windows-vm-image-tooling.md`](../learning/concepts/windows-vm-image-tooling.md).
- How this project instructs its AI agent, and context window vs. usage
  limits: [`concepts/agentic-coding.md`](../learning/concepts/agentic-coding.md).

## Retrospective

**Went well:** deciding topology/sizing/image/network/auth *before* writing
any Terraform; pushing back on hand-wavy answers instead of accepting them
(the differencing-disk reversal, the qemu-img recheck); pasting full,
unedited error output every time; capping debugging time explicitly instead
of letting a hard bug run indefinitely.

**To improve next time:** verify a consequential, hard-to-reverse choice's
hidden assumptions *before* building on it (the Azure image cost most of
this session's debugging time); keep one consistent elevated shell session
instead of switching windows; reach for ground-truth diagnostics (actual
logs/disk contents) earlier in a debugging loop rather than iterating on
guesses first.

Full checklist: [`docs/learning/howto/claude-code-session-best-practices.md`](../learning/howto/claude-code-session-best-practices.md).
