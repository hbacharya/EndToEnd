# ADR-008 ArgoCD QA Resource Sizing and Disabled Components

## Context

ArgoCD's official Helm chart (`argo/argo-cd`) ships default resource
requests/limits and a full component set (including Dex for SSO, and a
notifications controller) sized for general-purpose use, not for a single
6GB k3s worker VM. This project has no SSO/OIDC integration and no
alerting/notification integrations configured yet - both are still open
items on [`docs/roadmap/backlog.md`](../roadmap/backlog.md).

## Decision

Install ArgoCD with `infrastructure/helm/argocd/values-qa.yaml`, which:
- trims `controller`/`server`/`repoServer`/`redis` resource requests and
  sets memory limits (deliberately without CPU limits - CPU limits cause
  throttling, while memory limits prevent OOM cascades, a general practice
  and not specific to this project);
- disables the `dex` and `notifications` components entirely.

## Alternatives Considered

- **Install with the chart's untouched defaults.** Rejected: no reason to
  run components that do nothing yet (Dex has no SSO provider configured;
  notifications has no integrations configured), and default sizing isn't
  calibrated to this lab's resource ceiling. Per-workload resource tuning
  is a standard, low-cost Kubernetes lever regardless of VM size - see
  session 003's discussion on not treating available RAM as a hard
  architectural constraint.

## Consequences

Positive:
- Lower baseline resource usage on the shared worker node, leaving more
  headroom for Kafka/Redis/OpenSearch and the application pods as they're
  added in later phases.
- Establishes a `values-qa.yaml`/`values-live.yaml` split for ArgoCD
  itself, consistent with how the project already treats the app Helm
  charts ("Build Once, Deploy Many" - only values differ per environment).

Negative:
- Dex and notifications will need to be explicitly re-enabled and
  configured once SSO and alerting are actually built - an easy thing to
  forget if not tracked (tracked in [`docs/roadmap/backlog.md`](../roadmap/backlog.md)).

## Status

Accepted
