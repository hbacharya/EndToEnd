[← Back to session index](README.md)

# Session 003: QA Ansible, k3s Cluster, and ArgoCD Bootstrap

| Date | Tool |
| :--- | :--- |
| 2026-09-09 | Claude Code |

**Goal:** Phase 2 of [`ai/deployment-standards.md`](../../ai/deployment-standards.md)'s QA cluster plan - cluster
infrastructure only (Ansible, k3s, ArgoCD bootstrap), not the applications
themselves. Three open items were explicitly deferred from session 001 for
this session to confirm rather than assume: k3s vs. kubeadm, the Ansible
role/inventory structure, and where Ansible itself would run from.

## Outcome

Both VMs from session 001 are now a working k3s cluster with ArgoCD
installed and healthy. `qa-control-plane` and `qa-worker` both report
`Ready`; all five ArgoCD pods are `Running`. Config lives in
`infrastructure/ansible` (k3s) and `infrastructure/helm/argocd` +
`infrastructure/ansible/roles/argocd_bootstrap` (ArgoCD), fully reproducible
per [`docs/runbooks/qa-ansible.md`](../runbooks/qa-ansible.md), [`qa-k3s.md`](../runbooks/qa-k3s.md), and [`qa-argocd.md`](../runbooks/qa-argocd.md).

The session then continued into a full documentation-architecture review
pass, prompted by a user request to check for consistency - this produced
five new ADRs, a project-wide pass converting every inline doc
cross-reference into a real relative markdown link, a runbook numbering
convention change, a three-way split of the Ansible-related runbooks, six
new concept files, and two new cheatsheets. See "Key decisions" below for
what changed and why.

## Key decisions

- **k3s confirmed over kubeadm** - see [`docs/adr/ADR-004-qa-kubernetes-distribution-k3s.md`](../adr/ADR-004-qa-kubernetes-distribution-k3s.md).
- **Ansible control node: Ubuntu on WSL2**, not Debian, not a Docker
  container, not the control-plane VM itself. Chosen over Debian
  specifically because it matches the actual OS on the cluster VMs
  (troubleshooting skills transfer directly) and has far more beginner
  tutorials. Running Ansible from the control-plane VM itself was ruled
  out - it would couple the automation tool to a node it might rebuild.
- **SSH auth via `ssh-agent` bound to a fixed socket path**, reusing the
  same passphrase-protected key from session 001, rather than generating a
  second, passphrase-less automation key. Trade-off: one manual unlock per
  WSL2 session (mirrors Terraform's own per-session credential step).
- **Traefik and ServiceLB disabled at k3s install time** - see
  [`docs/adr/ADR-005-k3s-traefik-servicelb-disabled.md`](../adr/ADR-005-k3s-traefik-servicelb-disabled.md).
- **ArgoCD installed directly by Ansible via Helm** - the one deliberate
  exception to "ArgoCD owns every workload," since ArgoCD can't bootstrap
  itself. Tooling placement and QA sizing: [`docs/adr/ADR-006-ansible-control-node-and-helm-kubectl-placement.md`](../adr/ADR-006-ansible-control-node-and-helm-kubectl-placement.md)
  and [`ADR-008-argocd-qa-sizing-and-disabled-components.md`](../adr/ADR-008-argocd-qa-sizing-and-disabled-components.md).
- Service mesh (Istio vs. Linkerd) discussed and explicitly deferred -
  not enough services yet to justify the overhead either way; both now
  listed together in [`docs/roadmap/backlog.md`](../roadmap/backlog.md).
- **ADR scope widened to explicitly cover process decisions**, not just
  system architecture - `docs/adr/README.md`'s own definition
  ("architecture/process decisions") already covered control-node
  placement, SSH auth approach, and resource sizing; the first pass under
  applied it and left them as plain prose in the runbooks. Corrected by
  adding ADR-006, ADR-007, and ADR-008 alongside ADR-004/ADR-005, and
  trimming every runbook's "Design decisions" section down to links.
- **Runbook filenames dropped their numeric prefix**, unlike ADR/session
  filenames - the sequence now lives only in
  [`docs/runbooks/README.md`](../runbooks/README.md)'s index tables (split
  further into separate QA/LIVE tables). Nothing else in the repo
  references a runbook by position number, so, unlike ADRs and session
  notes, that index can be freely reordered later without any rename risk.
- **The Ansible control-node setup was pulled into its own runbook**
  (`qa-ansible.md`), split out of `qa-k3s.md` (formerly
  `qa-ansible-k3s.md`) - `qa-argocd.md` had been linking back into the k3s
  runbook for the same WSL2/SSH-key prerequisites, which was the original
  sign this needed splitting. Both `qa-k3s.md` and `qa-argocd.md` now just
  list `qa-ansible.md` as a shared prerequisite.

## Follow-ups

See [`docs/roadmap/backlog.md`](../roadmap/backlog.md) for the full list. Immediately next: MetalLB,
ingress-nginx, cert-manager (self-signed `ClusterIssuer`) - all as
ArgoCD-managed `Application` manifests, none of which exist yet.

## Notable learnings

Full detail and exact commands are in the runbooks themselves
([`docs/runbooks/qa-ansible.md`](../runbooks/qa-ansible.md), [`qa-k3s.md`](../runbooks/qa-k3s.md), [`qa-argocd.md`](../runbooks/qa-argocd.md)), each with a
"Known gotchas" section. Highlights:

- WSL2's `/mnt/c` mounting as effectively world-writable by default breaks
  two unrelated things (SSH key permission checks, and Ansible refusing to
  load `ansible.cfg`) - same root cause, one fix (`/etc/wsl.conf`
  `[automount]` options).
- A passphrase-protected SSH key hangs automation silently rather than
  erroring, in a non-interactive context - `ssh-agent -a <fixed-path>` is
  the standard fix.
- Ansible's `command` module tokenizes its argument string the same way a
  shell would, silently stripping quote characters - broke a jsonpath
  filter; switching to `kubectl wait --for=condition=...` avoided the
  whole class of problem.
- `kubectl wait --for=condition=Ready pods --all` fails on completed
  one-shot Helm hook Job pods, which finish and exit rather than staying
  Ready - needs `--field-selector=status.phase!=Succeeded`.
- Claude Code's own auto-mode safety classifier blocked the standard
  command for retrieving ArgoCD's initial admin password (decoding a
  Kubernetes Secret reads as credential exfiltration to an automated
  classifier) - had to be run by hand instead of by the assistant.
- **Neither `sudo` nor a `k3s` prefix is actually required for `kubectl`
  on this cluster** - verified directly against `qa-control-plane`, not
  just assumed. `k3s_server`'s `--write-kubeconfig-mode 644` makes the
  kubeconfig world-readable, and k3s's installer creates a plain `kubectl`
  symlink. Plain `kubectl` is also the form that carries over unchanged to
  LIVE (EKS), which has neither a `k3s` binary nor a root-owned kubeconfig
  file - now the standard form used throughout
  [`docs/cheatsheets/kubernetes-commands.md`](../cheatsheets/kubernetes-commands.md).

## Retrospective

**Went well:** confirming all three deferred open items through actual
discussion before writing any playbook, rather than defaulting to what was
sketched in the pre-k3s-decision rough notes; verifying each layer before
building the next (manual SSH, then `ansible ping`, then the real
playbook); being corrected on a wrong assumption (WSL2 "already installed
and ready" turned out to mean only Docker Desktop's internal minimal
distro) rather than that being caught later mid-build; during the later
documentation pass, systematically converting every inline cross-reference
across the whole `docs/` tree into a real, correctly-relative link rather
than leaving the earlier backtick-only convention half-fixed, and
verifying the `sudo`/`k3s kubectl` question empirically instead of just
carrying forward habit into a cheatsheet meant to be copy-paste reliable.

**To improve next time:** the jsonpath-quoting and completed-Job-pod wait
bugs were both found by running against real infrastructure rather than
anticipated - reading each new `command`/`wait` invocation once more
skeptically before running it against the real VMs would have caught at
least the quoting one sooner. Separately, a few documentation conventions
(ADR scope, runbook numbering, which content belongs in which runbook) got
settled through multiple rounds of revision within this one session, after
files had already been written against the earlier version - worth
pausing to settle a new documentation convention explicitly before
generating many files against it, the same discipline already applied to
infrastructure decisions like k3s vs. kubeadm.

Full checklist: [`docs/learning/howto/claude-code-session-best-practices.md`](../learning/howto/claude-code-session-best-practices.md).
