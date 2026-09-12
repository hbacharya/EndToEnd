[← Back to ADR index](README.md)

# ADR-008 ArgoCD QA Resource Sizing and Disabled Components

## Context

ArgoCD's official Helm chart (`argo/argo-cd`) ships default resource
requests/limits and a full component set (including Dex for SSO, and a
notifications controller) sized for general-purpose use, not for a
single, resource-constrained k3s worker VM. This project has no SSO/OIDC
integration and no alerting/notification integrations configured yet.

## Decision

Install ArgoCD with `infrastructure/helm/argocd/values-qa.yaml`, which:

- Trims resource requests for `controller`, `server`, `repoServer`, and
  `redis`, and sets memory limits - but not CPU limits, since CPU limits
  cause throttling while memory limits just prevent OOM cascades (a
  general practice, not specific to this project).
- Disables the `dex` and `notifications` components entirely, since
  nothing uses them yet.

## Alternatives Considered

- **Install with the chart's untouched defaults.** Rejected: no reason to
  run components that do nothing yet (Dex has no SSO provider configured;
  notifications has no integrations configured), and the default sizing
  isn't tuned to this lab's resources. Tuning per-workload resources is a
  normal, low-cost thing to do in Kubernetes, regardless of VM size.

## Consequences

Positive:
- Lower baseline resource usage on the shared worker node, leaving more
  headroom for Kafka/Redis/OpenSearch and the application pods as they're
  added later.
- Gives ArgoCD its own `values-qa.yaml`/`values-live.yaml` split, matching
  how the project already handles the app Helm charts ("Build Once,
  Deploy Many" - only values differ per environment).

Negative:
- Dex and notifications will need to be explicitly turned back on and
  configured once SSO and alerting are actually built - easy to forget if
  it isn't tracked somewhere.

## Status

Accepted
