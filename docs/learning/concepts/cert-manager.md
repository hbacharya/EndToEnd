[← Back to learning index](../README.md)

# cert-manager concepts

cert-manager is a Kubernetes controller that automates issuing,
renewing, and attaching TLS certificates, using its own CRDs to declare
what's needed instead of generating and copying certificate files by
hand. This assumes the basic TLS/PKI concepts it automates - see
[`tls.md`](tls.md) first if terms like certificate, CA, trust store, or
ACME aren't already familiar.

---

## What it does

Three separate jobs, all driven by reconciling `Certificate` objects the
same way any other Kubernetes controller reconciles anything: watch,
compare, act.

### ▸ Issuing

Example: you want HTTPS for `argocd-qa.local`.

1. You add one object of `kind: Certificate` to the cluster (e.g.
   `kubectl apply`, or synced in by ArgoCD like everything else here),
   naming that hostname, which `ClusterIssuer` should sign it, and which
   `Secret` to store the result in. Nothing cryptographic exists yet -
   just that declaration.
2. cert-manager's controller notices it, and only now does the real
   work:
   - Generates a private key.
   - Builds a Certificate Signing Request (CSR) from that key and the
     hostname.
   - Sends the CSR to the named issuer and gets a signed certificate
     back - an **ACME** issuer (e.g. Let's Encrypt) sends it off to that
     public CA's own servers to be signed; a **`ca`**-type issuer (the
     self-signed lab example below) signs it right there, in-cluster,
     using the CA's private key straight out of a `Secret`.
   - Writes the private key and signed certificate into that `Secret` -
     the first moment an actual certificate exists anywhere.

- **`Issuer` vs. `ClusterIssuer` scope:** `Issuer` is namespaced - only
  `Certificate`s in that same namespace can reference it; `ClusterIssuer`
  is usable from any namespace.
  - Use `ClusterIssuer` by default - one shared CA for the whole cluster,
    as here.
  - Reach for `Issuer` only for per-namespace isolation - e.g. a
    multi-tenant cluster where each customer's namespace has its own
    credentials that must never be usable from another customer's
    namespace.

### ▸ Renewing

cert-manager tracks a certificate's own expiry itself and automatically
requests a fresh one well before it arrives, with no manual step.

- By default, renewal happens once around two-thirds of the
  certificate's lifetime has passed - well ahead of actual expiry.
- The same `Secret` is updated in place - no new `Certificate` object
  needed. This is what "rotation" (see `tls.md`) looks like in practice
  here.
- **Renewing a CA can break trust:** by default a renewal also creates a new
  key, so machines that imported the old CA stop trusting it. Our lab CA
  therefore lasts 10 years and keeps its key (`rotationPolicy: Never`). The
  trade-off: if that key leaks, it stays trusted until you replace the CA and
  remove it from each machine.

### ▸ Attaching

Other resources - an Ingress's `tls.secretName`, for instance - just
reference the `Secret` cert-manager maintains, by name.

- "Attaching" a certificate is really just pointing at the right Secret
  name; whatever's consuming it stays unaware cert-manager exists at
  all.
- cert-manager's job ends the moment that `Secret` is up to date - it
  never touches the Ingress (or whatever else) that references it.

## Simple example: getting ArgoCD onto HTTPS

Say ArgoCD's UI needs to be reachable over HTTPS through an Ingress.
cert-manager's role is narrow: hand that Ingress a real, trusted
certificate for ArgoCD's hostname - it doesn't touch ArgoCD itself.

1. Set up a `ClusterIssuer` cert-manager can sign with, once per cluster
   (see below for the two common ways to get one).
2. Request a `Certificate` for ArgoCD's specific hostname, referencing
   that `ClusterIssuer` and naming which `Secret` to store the result in.
3. Point ArgoCD's Ingress at that same Secret name (`tls.secretName`).
   The Ingress controller then serves HTTPS using the certificate
   cert-manager keeps renewed automatically - zero changes to ArgoCD's
   own install.

## Getting a `ClusterIssuer`: public CA vs. self-signed

Step 1 above needs a `ClusterIssuer` to already exist - which kind
depends on whether there's a real, publicly resolvable domain.

- **With a real domain:** use a public `ClusterIssuer`, e.g. Let's
  Encrypt - cert-manager runs the ACME challenge for you automatically,
  no manual chain to build.
- **With no real domain (a lab/local cluster):** nothing public can
  issue a certificate for a hostname nobody else can resolve, so build a
  private CA once instead, self-signed:
  1. A bootstrap `Issuer` that mints one root CA `Certificate`
     (`selfSigned: {}`).
  2. That CA `Certificate` itself (`isCA: true`), signed by the
     bootstrap `Issuer`.
  3. A `ClusterIssuer` that signs with that CA's `Secret` - used for
     every real certificate from then on, instead of a fresh random root
     each time.
- Either way, everything from step 2 onward above works identically -
  the rest of the flow doesn't care which kind of `ClusterIssuer` is
  behind it. The only difference a self-signed `ClusterIssuer` leaves
  behind is the trust-store step below - see `tls.md`'s "Trust store"
  section for why that's needed at all.

## Trusting the self-signed CA locally

The Kubernetes-specific steps for the trust-store import `tls.md`
explains conceptually - a one-time step per workstation, not something
repeated per hostname.

1. Export the CA's public certificate (the `ca.crt` field, never the
   private key) from the `Secret` the bootstrap `Certificate` wrote it
   to.
2. Copy that file to whatever machine's browser needs to trust it.
3. Import it into that machine's OS/browser trust store (e.g. Windows'
   "Trusted Root Certification Authorities").
4. Restart the browser so it picks up the change.
- This is a per-workstation, per-user convenience, entirely optional -
  nothing in the cluster depends on it. Skipping it just means a
  click-through warning on every visit instead of a clean padlock.
