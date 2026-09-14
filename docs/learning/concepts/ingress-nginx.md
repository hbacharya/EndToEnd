[← Back to learning index](../README.md)

# ingress-nginx concepts

ingress-nginx is an Ingress controller - the actual software that reads
Kubernetes `Ingress` resources and does the hostname/path-based HTTP(S)
routing they describe, built on top of nginx.

---

## What is it?

One specific implementation of the Ingress controller Kubernetes' own
`Ingress` object depends on to do anything.

- `Ingress` is just a routing rule - it declares what should happen, not
  what makes it happen. ingress-nginx is the piece that actually reads
  those rules and configures a real proxy to match.
- Several other Ingress controllers exist (Traefik, HAProxy, cloud-
  provider-specific ones); ingress-nginx is simply a common, general-
  purpose choice.

## Why do we need it?

An `Ingress` object with no controller running just sits there,
unfulfilled - creating one doesn't cause any routing to actually happen
by itself.

- Without a controller, every app would instead need its own
  `LoadBalancer` Service to be reachable from outside - a separate
  external IP and certificate per app, instead of one shared entry
  point.

## What it does

Runs as a regular workload in the cluster, watching every `Ingress`
resource and keeping its own routing config in sync with them.

- Typically fronted by a `type: LoadBalancer` Service, so it has one
  stable external entry point for all the Ingress-routed traffic behind
  it.
- Watches every `Ingress` resource cluster-wide and continuously
  regenerates its internal nginx config to match - a new or changed
  `Ingress` takes effect automatically, no restart or manual step
  involved.
- **`ingressClassName` decides who claims an `Ingress`:** ingress-nginx
  only picks up an `Ingress` if its `ingressClassName` matches (`nginx`,
  by default) - a cluster running more than one Ingress controller at
  once needs this set explicitly, or the wrong controller (or none) may
  claim it.

## Simple example

Say you want `my-app.example.com` routed to the `my-app` Service on port
80.

1. You create an `Ingress` naming that hostname, that backend Service,
   and setting `ingressClassName: nginx` - which is what tells
   ingress-nginx specifically (and not some other controller) to claim
   this one.
2. ingress-nginx notices it and regenerates its internal nginx config to
   route that hostname to that Service - automatically, no restart or
   manual step.
3. Any ingress-nginx-specific behavior beyond the plain `Ingress` spec -
   forcing HTTP to the backend, custom timeouts, and so on - is set via
   its own `nginx.ingress.kubernetes.io/*` annotations on the same
   `Ingress` object.
