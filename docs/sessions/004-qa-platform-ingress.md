[← Back to session index](README.md)

# Session 004: QA Platform Ingress (cert-manager, ingress-nginx, MetalLB, App-of-Apps)

| Date | Tool |
| :--- | :--- |
| 2026-09-10 | Claude Code |

**Goal:** Phase 3 of the QA cluster plan - get the cluster ready to expose
real workloads through ingress, with ArgoCD managing everything from here
on via an App-of-apps pattern: cert-manager with a self-signed
`ClusterIssuer`, ingress-nginx, an App-of-apps root `Application`, and
ArgoCD's own UI reachable at `https://argocd-qa.local` instead of
`kubectl port-forward`. Four open items were explicitly flagged to confirm
rather than assume, mirroring session 003's approach: ingress exposure
mechanism, the hosts-file/CA-trust manual steps, and the App-of-apps
folder layout.

## Outcome

Fully applied and verified against the real cluster, not just authored.
All seven `Application`s (`root-app-of-apps`, `metallb`, `cert-manager`,
`metallb-config`, `cert-manager-config`, `ingress-nginx`,
`argocd-ingress`) show `Synced`/`Healthy`; `ingress-nginx-controller` got
`192.168.1.210` from MetalLB's pool; `argocd-server-cert` shows
`READY: True`; and `https://argocd-qa.local` is reachable from Windows
with a trusted padlock (CA imported) after the hosts-file entry. Getting
there took three additional real fixes beyond what was authored earlier
in the session - see "Key decisions" and "Notable learnings" below:
the private-repo credential gap (ADR-011), a stale live `root-app.yaml`
spec that a git-only edit didn't reach, and the repo simply never having
been pushed to GitHub in the first place. Unlike session 003, this
session's file-authoring and its apply-and-debug-against-the-real-cluster
step were split across two sittings rather than one - but both did
happen, end to end, within the session.

## Key decisions

- **MetalLB over NodePort** for exposing ingress-nginx - see
  [`docs/adr/ADR-009-ingress-nginx-exposure-via-metallb.md`](../adr/ADR-009-ingress-nginx-exposure-via-metallb.md).
  Chosen because the backlog already grouped MetalLB with ingress-nginx as
  one immediate-next package, and doing it now avoids re-touching the
  ingress-nginx Service config later.
- **Import the self-signed CA into Windows' trusted root store**, rather
  than clicking through a browser warning on every visit - a one-time
  admin-rights step (like the hosts-file entry) for a lab expected to be
  opened often. Required a two-step cert-manager `Issuer` -> CA
  `Certificate` -> `ClusterIssuer` chain rather than a single flat
  self-signed `ClusterIssuer`, since a flat one mints a new unpredictable
  root per certificate and can't be usefully imported anywhere.
- **App-of-apps split by category** (`applications/platform/` vs.
  `applications/workloads/`), root `Application` bootstrapped once via
  `kubectl apply` (automated by a new Ansible role, not a manual
  click), custom `AppProject`s deferred until there's an actual RBAC need
  beyond organizational separation - see
  [`docs/adr/ADR-010-argocd-app-of-apps-structure.md`](../adr/ADR-010-argocd-app-of-apps-structure.md).
- **Chart versions pinned** for the three new ArgoCD-managed charts
  (`metallb` 0.16.1, `cert-manager` 1.21.1, `ingress-nginx` 4.15.1) via
  `targetRevision`, verified against live upstream chart repos rather than
  assumed from memory - flagged the existing `argo/argo-cd` chart install
  as unpinned by comparison (session 003 gap, tracked in the backlog, not
  fixed this session).
- **Trunk branch corrected to `main` directly in ADR-001, not via a new
  superseding ADR.** The drift between ADR-001 (named `develop`) and the
  actual repo (only `main` ever existed), surfaced while setting
  `targetRevision` on the new `Application` manifests, was first treated
  as a decision change (a since-reverted `ADR-011`). On reflection, the
  actual decision ADR-001 recorded was "single trunk branch, no long-lived
  per-environment branches" - the specific label was never a considered
  choice with real alternatives, just a naming slip that was never
  actually implemented. Corrected `develop` -> `main` in place in
  ADR-001's Decision/Consequences text and throughout ADR-002, leaving
  only the "Alternatives Considered" description of the rejected
  three-branch model (`develop`/`qa`/`main` as three *distinct* branches)
  untouched, since blindly replacing `develop` there would have collided
  with that same sentence's own `main` and produced nonsense. Also updated
  `ai/deployment-standards.md`. This is a narrower use of "correct an
  error" than this repo's usual "write a new ADR to change a decision"
  rule - justified here because the project is still in its early phase
  and the label was never actually a decision, but not a precedent for
  editing ADRs freely going forward.
- **ArgoCD's own ingress rebuilt as a bolt-on `Application`
  (`infrastructure/helm/argocd-ingress`) instead of living inside the
  `argo-cd` Helm release.** The first version of this work added
  `server.ingress` and `configs.params."server.insecure"` straight into
  `infrastructure/helm/argocd/values-qa.yaml` - functional, but it meant
  any future change to that config needed a manual Ansible re-run, since
  nothing watches that file for drift. Reworked, prompted by a
  user-supplied example, into a separate `Ingress` + `Certificate` that
  just points at the existing `argocd-server` Service - needs no change to
  the `argo-cd` release at all, so it syncs like any other ArgoCD
  `Application`. Trade-off accepted: `argocd-server` keeps serving its own
  internal self-signed TLS, so ingress-nginx re-encrypts to it on the
  backend leg without verifying that cert
  (`backend-protocol: "HTTPS"` + `proxy-ssl-verify: "off"`) - two TLS hops
  instead of one, in exchange for zero ongoing Ansible dependency. This was
  a real, deliberate alternative to making ArgoCD *fully* self-managed
  (an `Application` that manages the `argo-cd` release itself) - self-management
  was considered and set aside for now, since a bad change to a
  self-managed ArgoCD `Application` risks the one component that would
  normally auto-heal it being the thing that's broken; the bolt-on Ingress
  carries no such risk (worst case, you lose external access and fall back
  to `kubectl port-forward`).
- **The two Ansible playbooks merged into one.** `argocd-bootstrap.yml`
  (install ArgoCD) and `argocd-apps-bootstrap.yml` (seed the root
  `Application`) were originally separate files/invocations, split for
  conceptual clarity (one is occasionally re-run for ArgoCD's own config
  changes; the other is truly one-time). On review, that distinction
  doesn't require two commands: `argocd_bootstrap`'s last task already
  waits for ArgoCD's pods to report `Ready`, so nothing blocks running
  `argocd_apps_bootstrap` immediately after in the same playbook. Merged
  into one `argocd-bootstrap.yml` with both roles in sequence; the roles
  themselves stay separate so the re-run-frequency distinction is still
  visible in the code, just not in the command count.
- **ArgoCD's access to this private repo via an SSH deploy key** - see
  [`docs/adr/ADR-011-argocd-private-repo-access-via-deploy-key.md`](../adr/ADR-011-argocd-private-repo-access-via-deploy-key.md).
  A real gap, not caught during authoring: nothing built earlier this
  session registered any credential for ArgoCD to clone
  `hbacharya/EndToEnd` with, and it's a private repo. Only surfaced once
  `root-app-of-apps` was actually applied to the real cluster and sat at
  `SYNC STATUS: Unknown` indefinitely. Chose a repo-scoped, read-only
  deploy key over a personal access token, consistent with this project's
  existing SSH-based auth pattern for Ansible. The credential itself is a
  manually-created Kubernetes Secret, never committed to git.

## Follow-ups

See [`docs/roadmap/backlog.md`](../roadmap/backlog.md). Notably:
- Pin the `argo/argo-cd` chart version in `argocd_bootstrap`'s Helm
  install command, for consistency with the three charts pinned this
  session.
- Kafka, Redis, OpenSearch, and the three `todo-*` apps still have no
  `Application` manifests - `applications/workloads/` is intentionally
  still empty.

## Notable learnings

- **The argo-cd Helm chart has no top-level `server.insecure` boolean** -
  it's set via a flat dotted-key params passthrough
  (`configs.params."server.insecure"`), a known chart footgun if written
  as a naturally-nested `server: insecure:` instead. Ended up not needing
  this at all once the ingress moved to a bolt-on `Application` (see Key
  decisions) - kept here since it's still a real gotcha worth knowing if
  the `argo-cd` release's own ingress config is ever touched directly in
  the future.
- **MetalLB's Service annotation prefix changed** from
  `metallb.universe.tf/address-pool` (older docs/examples) to the current
  `metallb.io/address-pool`.
- Verified upstream chart schemas (ArgoCD ingress shape, cert-manager's
  `crds.enabled`, ingress-nginx's `controller.service.type`, MetalLB's
  CRD shapes) against live docs via a research subagent before writing any
  manifest, rather than relying on training-data memory of Helm chart
  values that change across versions - worth doing again for any future
  third-party chart integration, given how easily a plausible-looking but
  outdated key silently no-ops.
- **A `helm upgrade --install` chart-download timeout turned out to be a
  one-off transient failure**, not a real bug - diagnosed by isolating
  variables one at a time (curl HEAD for basic reachability, a real curl
  download for MTU/large-transfer issues, `helm pull`/`helm upgrade`
  directly to separate Ansible from Helm) rather than guessing at a fix. A
  plain retry of the original `ansible-playbook argocd-bootstrap.yml`
  succeeded.
- **Editing `root-app.yaml` in git does nothing to the live cluster by
  itself.** It's deliberately excluded from ArgoCD's own recursive sync
  (ADR-010), so after changing its `repoURL` to the SSH form, the live
  `Application` object kept running the old (HTTPS, unauthenticated) spec
  until the Ansible playbook was explicitly re-run to re-apply it - visible
  in `kubectl describe application root-app-of-apps`'s `Spec.Source.Repo
  URL` still showing the old value after the git-only edit. Any future
  change to this one file needs the same manual re-apply, unlike every
  other `Application` in the repo.
- **ArgoCD only ever sees what's actually pushed to the remote it's
  configured to watch** - obvious in hindsight, but this whole session's
  work had been authored and edited locally without ever being committed
  or pushed, so the very first sync attempt failed with `app path does not
  exist` even after the private-repo credential problem was fixed. Worth
  treating "has this actually been pushed?" as a standing question before
  troubleshooting *why* ArgoCD can't find something, not after.

## Retrospective

**Went well:** confirming the three genuinely open decisions (ingress
exposure mechanism, CA trust handling, App-of-apps layout) before writing
any manifest, same discipline as session 003's three deferred items;
catching and flagging the ADR-001/`main` branch-name drift and the
unpinned `argo/argo-cd` chart gap as they surfaced mid-task rather than
silently working around them without a record; verifying upstream Helm
chart schemas against live sources instead of guessing, given this
infrastructure will actually be applied to a real cluster; diagnosing the
Helm chart-download timeout methodically (curl HEAD, then a real curl
download to rule out MTU/large-transfer issues, then `helm pull`/`helm
upgrade` directly to isolate Ansible from Helm) rather than guessing at a
fix, which correctly identified it as a one-off transient failure rather
than something requiring a config change.

**To improve next time:** nothing checked, while authoring
`root-app.yaml`, whether ArgoCD would actually be able to clone this repo
- it's private, and no credential was registered anywhere, which only
surfaced once the manifest was applied to the real cluster and sat at
`SYNC STATUS: Unknown`. "Does ArgoCD need a credential for this repo" is
exactly the kind of question that should have been asked *before*
building the App-of-apps bootstrap in ADR-010, the same way ingress
exposure and CA trust handling were confirmed up front - repo visibility
just wasn't on that list. Worth adding "is the source repo public or
private" as a standing question for any future GitOps/CI integration in
this project, not just this one. Separately, didn't flag "this has to
actually be committed and pushed before ArgoCD can see any of it" until
the sync error forced the question - worth stating that explicitly up
front on any future GitOps-related work, the same way the private-repo
question now is. And after editing `root-app.yaml`'s `repoURL`, didn't
anticipate that a git-only edit wouldn't reach the live cluster (it's the
one file deliberately outside ArgoCD's own sync) - cost an extra
describe/re-run cycle to notice the live spec still showed the old URL;
worth remembering as a standing exception whenever `root-app.yaml`
specifically is touched again.

Full checklist: [`docs/learning/howto/claude-code-session-best-practices.md`](../learning/howto/claude-code-session-best-practices.md).
