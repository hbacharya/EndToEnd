[← Back to session index](README.md)

# Session 008: Ansible/ArgoCD/Helm Concepts Review, TLS Split, and Helm-vs-Kustomize Decision

| Date | Tool |
| :--- | :--- |
| 2026-09-15 | Claude Code |

**Goal:** Continue the concept-doc review pattern from session 007 -
apply the same "one-line intro, then bullets, no project-specific
history" treatment to `ansible.md`, `helm.md`, and `argocd.md`, verifying
each against the actual repo rather than trusting the existing text.

## Outcome

- Rewrote `docs/learning/concepts/ansible.md`: added a "how it works"
  overview with prerequisites, reordered Role before Playbook (Playbook
  was forward-referencing an undefined term), added a "Running a
  playbook, and authenticating" section covering SSH key/password auth,
  the `ssh-agent` passphrase-caching mechanism, and simplified the
  Inventory subsection for a first-time reader (bare list -> named
  groups -> `:children`).
- Rewrote `docs/learning/concepts/helm.md`: added an "Installing the Helm
  CLI" section, a chart-vs-template distinction, a plain-manifest-vs-
  template-vs-rendered-output example, a concrete `values-qa.yaml`/
  `values-live.yaml` side-by-side example, and a generic Helm-vs-
  Kustomize comparison (dropped the old "this project hasn't adopted it"
  framing).
- Rewrote `docs/learning/concepts/argocd.md`: added `targetRevision`
  version-pinning (with the actual `ingress-nginx` `4.15.1` example),
  Sync's `prune`/`selfHeal` flags and Sync-Status-vs-Health-Status,
  Sync waves, and a private-repo SSH deploy-key walkthrough matching the
  actual imperative `kubectl create secret`/`kubectl label` commands used
  in `docs/runbooks/qa-platform-ingress.md`. **Caught the doc
  significantly out of date in the process**: it said Application/
  Project/App-of-Apps "don't exist yet," but `infrastructure/argocd/`
  already has a full root Application plus 6 platform Applications using
  sync waves - none of that was reflected before this session.
- Split `cert-manager.md`'s TLS/PKI fundamentals into a new, tool-
  agnostic `docs/learning/concepts/tls.md` (certificate, key pair, CA,
  the CSR process, self-signed certificates, chain of trust, trust
  store, ACME/Let's Encrypt, certificate rotation, the handshake) -
  mirrors the existing `kubernetes.md`-vs-`k3s.md` split. `cert-
  manager.md` itself went through many rounds of user-driven refinement
  before landing on a version that reads correctly end-to-end (see
  Notable learnings).
- Added two more new concept docs, `ingress-nginx.md` and `metallb.md`,
  each kept intentionally small (What is it? / Why do we need it? / What
  it does / a plain-words example, no YAML).
- Added a "Custom Resource Definition (CRD)" section to `kubernetes.md`
  (used across cert-manager/ArgoCD/MetalLB docs but never previously
  defined).
- Restructured `docs/learning/README.md`'s Concepts table: alphabetical
  order, `.md` dropped from the display name, column renamed `Concept`,
  "index" dropped from both section titles, and the "Related, elsewhere
  in the repo" section removed as redundant.
- **Decided and recorded a real standards change**: Kustomize now owns
  this project's own app deployment (`todo-api/ui/worker`, once
  containerized); Helm is reserved for public/vendor charts only
  (ArgoCD, cert-manager, ingress-nginx, MetalLB, and Kafka/Redis/
  OpenSearch later). Updated `ai/deployment-standards.md`'s Tooling
  Boundaries and Folder Map, and the matching `docs/roadmap/backlog.md`
  item, to reflect the decision (not yet implemented - no apps are
  containerized yet).
- Added a "nice to have" backlog item: mirror/vendor third-party Helm
  charts instead of always referencing the upstream chart repo live -
  motivated by a real gap surfaced while discussing `targetRevision`
  (see Notable learnings).

## Key decisions

- Kustomize for this project's own app manifests; Helm stays for public/
  vendor charts - see `ai/deployment-standards.md`'s Tooling Boundaries.
- Concept-doc callout bullets should never use the generic label
  "Common trip-up" - each callout gets a specific, descriptive topic name
  instead, so the doc is scannable without reading the full sentence
  (saved as the `concept-doc-descriptive-callout-labels` memory). ~9
  pre-existing "Common trip-up" labels across `ansible.md`, `argocd.md`,
  and the new networking docs were not swept this session - flagged to
  the user, deferred.
- `cert-manager.md`'s and `ingress-nginx.md`'s/`metallb.md`'s "Simple
  example" sections use a plain-words numbered walkthrough ("you want X,
  here's what happens"), not a YAML dump - the user redirected away from
  YAML-first examples for these consistently enough that this should be
  the default going forward for this kind of doc, not just this session.

## Follow-ups

- Sweep the remaining "Common trip-up" labels (ansible.md x4, argocd.md
  x3 or fewer after this session's edits, helm.md x1) to descriptive
  names, plus any in the untouched `kubernetes.md`/`k3s.md`/`wsl2.md`.
- The Kustomize decision is recorded but not implemented - revisit once
  the `todo-*` apps are actually containerized.
- Chart-mirroring/vendoring nice-to-have (docs/roadmap/backlog.md) is
  unstarted, deliberately deferred until closer to a real LIVE build-out.

## Notable learnings

- A pinned version string (`targetRevision`) is not the same guarantee as
  pinned *content* - nothing stops an upstream chart repo from serving
  different bytes under an already-published version (mistake or
  compromise), and with `selfHeal: true` (used by every Application in
  this cluster) ArgoCD would apply that silently. This surfaced from the
  user's own question about air-gapped/DockerHub-only LIVE access, not
  from anything already in the docs.
- A common real-world misconception worth documenting explicitly: the CA
  never generates or sees the private key - the requester generates the
  key pair, builds a CSR from the *public* half, and only that goes to
  the CA. This took a few rounds of back-and-forth to land clearly (the
  user's intuition, going in, was that a CA like DigiCert generates the
  key).
- `Issuer` vs. `ClusterIssuer` didn't click from a one-line "namespaced
  vs. cluster-wide" definition - it needed a concrete real-world scenario
  (a multi-tenant cluster where each customer's namespace has its own
  ACME/DNS credentials that must never cross into another customer's
  namespace) before the actual purpose of the scoping made sense.

## Retrospective

**Went well:** The same interactive, user-driven refinement loop from
session 007 worked again, especially on `cert-manager.md`'s "Issuing"
subsection - it went through many rounds (personifying the `Certificate`
object incorrectly, an unclear "step 3/4" cross-reference after
restructuring, "cert-manager issues" contradicting "cert-manager isn't a
CA") before landing on a version that reads correctly in one pass. Each
round traced back to a real, specific misconception rather than vague
dissatisfaction, which made each fix precise rather than a rewrite.

**To improve next time:** Initial drafts leaned toward comprehensive,
YAML-heavy reference style (full multi-resource examples, dense
parenthetical explanations packing three facts into one clause) before
being trimmed down to what a first-time reader actually needed. For a
concept doc explicitly aimed at someone with real, stated knowledge gaps
(as opposed to a reference for an already-experienced reader), default
to the plain-words/narrative-first version immediately rather than
writing the dense version first and simplifying only after being asked.
