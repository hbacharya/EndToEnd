[← Back to session index](README.md)

# Session 007: Docs Navigation Pass, QA Teardown Runbook, and Kubernetes Concepts Deep-Dive

| Date | Tool |
| :--- | :--- |
| 2026-09-14 | Claude Code |

**Goal:** Continue documentation upkeep from earlier sessions - add
consistent cross-navigation links throughout `docs/`, split out a
destroy-only QA runbook, and build out
`docs/learning/concepts/kubernetes.md` from a short glossary into a full
interactive learning reference.

## Outcome

- Added `[← Back to ... index]` links to every file across
  `docs/runbooks`, `docs/adr`, `docs/sessions`, `docs/roadmap`,
  `docs/cheatsheets`, `docs/troubleshooting`, and
  `docs/learning/{concepts,howto,resources}`, plus each `docs/` subfolder's
  own `README.md` linking back to the root `README.md`'s documentation
  table.
- Converted `docs/learning/README.md`'s bullet-point indexes to tables
  (matching the root `README.md` and `docs/runbooks/README.md`), and
  trimmed its redundant intro/maintenance-instruction text.
- Added `docs/runbooks/qa-teardown.md` - destroy-only (`terraform destroy`
  + optional golden-image wipe + verification), deliberately scoped away
  from also covering rebuild, since rebuild steps already exist correctly
  sequenced across the other individual runbooks and duplicating them
  would create a second copy to keep in sync.
- Reviewed and trimmed several `docs/learning/concepts/*.md` files
  (`agentic-coding.md`, `qa-vm-provisioning.md`, `wsl2.md`, `k3s.md`) -
  removed project-specific/session-specific history and cross-file links,
  converted remaining prose into a consistent "one-line intro, then
  bullets" shape.
- Moved a troubleshooting write-up (WSL2's `/mnt/c` mount permissions
  breaking SSH/Ansible) out of `wsl2.md` into a new
  `docs/troubleshooting/wsl2-mnt-c-world-writable.md` entry, since it was
  symptom/fix content that belonged there, not in a concepts doc.
- Rebuilt `docs/learning/concepts/kubernetes.md` from a short glossary
  into a full reference, driven by the user's own interactive learning
  process (clarifying questions, corrections, restructuring requests)
  rather than a single upfront write. Final structure: Node, Control
  Plane (API server/etcd/Scheduler/Controller manager/reconciliation
  loop), Workload + Types of Workloads (Pod/ReplicaSet/Deployment/
  StatefulSet/DaemonSet/Job/CronJob, plus a "choosing the right type"
  decision guide), Service (ClusterIP/NodePort/LoadBalancer +
  `port`/`targetPort`/`nodePort`), Ingress, Service Routing Internals
  (EndpointSlice/`kube-proxy`), Storage (PV/PVC/StorageClass), ConfigMap &
  Secret, Namespace, Node placement (Taint/Toleration +
  Affinity/Anti-affinity), Resource requests/limits + HPA, and Probes
  (Readiness/Liveness/Startup). A single running `checkout` example
  threads through most sections for continuity.
- Updated `docs/roadmap/backlog.md`: added Ocelot as a concrete API
  Gateway candidate, added Envoy to the Service mesh line with a note
  about handling in-flight request failures a plain LoadBalancer can't,
  and added Prometheus under Observability.

## Key decisions

- Runbooks stay unnumbered kebab-slug filenames (existing convention);
  `qa-teardown.md` covers destroy only, not destroy+rebuild combined.
- Concept docs under `docs/learning/concepts/` should stay generic and
  project-reference-free where possible - see Notable learnings.
- Every section/subsection in a concept-style doc opens with a one-line
  plain-text introduction before any bullets - saved as a standing
  convention (`concept-doc-one-liner-intro` memory).
- In this learning project, a backlog/roadmap item's learning value alone
  justifies trying it now, without waiting for "enough scale" or
  production necessity - general reasoning, not specific to any one
  technology (`learning-value-justifies-adoption` memory).

## Follow-ups

- Candidate additions to `kubernetes.md` discussed but not yet added:
  RBAC, NetworkPolicy, PodDisruptionBudget, Init containers.
- `docs/roadmap/backlog.md`'s Service mesh and API Gateway items remain
  unimplemented - this session only enriched their descriptions.

## Notable learnings

- Introducing foundational/infrastructure concepts before the things that
  depend on them reads better than the reverse - this shaped both an
  early Node-before-Pod reordering and, later, moving "Control Plane" to
  sit right after "Node."
- A label and a label selector are two independent, one-directional
  declarations - the label lives on the Pod (`metadata.labels`), the
  selector lives on the Service - neither side declares or knows about
  the other. An earlier phrasing implied Pods declare nothing at all,
  which needed correcting.

## Retrospective

**Went well:** Treated the Kubernetes concepts doc as a genuinely
interactive teaching tool rather than a one-shot document dump - the
user's own questions (e.g. "is ClusterIP an IP for a pod or service or
node?", "does NodePort assign a port per pod?") directly drove what got
explained, in what depth, and in what order, producing a doc structured
around actual points of confusion rather than a generic API reference.

**To improve next time:** Project-specific self-references (e.g. "this
project's own setup") crept back into concept docs more than once after
already being asked to be removed earlier in the very same file's review
- should default to keeping concept docs vendor/project-agnostic from the
first draft, rather than needing repeated correction on the same file.
