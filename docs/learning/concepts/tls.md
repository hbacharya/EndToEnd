[← Back to learning index](../README.md)

# TLS/HTTPS concepts

TLS (Transport Layer Security) is the encryption protocol behind HTTPS.
This is a glossary of the certificate and trust concepts that make it
work, independent of any specific tool - cert-manager, Kubernetes, or
otherwise.

---

## Certificate

A digitally signed document binding a public key to an identity, like a
hostname.

- Contains: a public key, who it identifies (a hostname/domain), who
  signed it, how long it's valid for, and the signature itself.
- The matching *private* key stays secret on the server - proving it
  holds that private key is how a server proves it really owns the
  certificate, during the handshake below.

## Public/private key pair

The cryptographic foundation everything else here is built on.

- Two mathematically linked keys: whatever one encrypts, only the other
  can decrypt.
- The **public key** is shared freely, embedded right in the
  certificate. The **private key** is kept secret and never leaves the
  server.

## Certificate Authority (CA)

An entity trusted to vouch for certificates by signing them.

- Signing a certificate means the CA used its own private key to
  cryptographically attest "this public key really does belong to this
  hostname."
- Could be a public CA (Let's Encrypt, DigiCert, ...) or a private one
  you run yourself (a self-signed CA).

## Getting a certificate signed: the CSR process

How a certificate actually comes into existence - the same sequence
whether the CA is a public one (Let's Encrypt, DigiCert) or a private,
self-signed one.

- The **requester** (whoever needs the certificate - not the CA)
  generates the public/private key pair first. The CA never generates,
  or even sees, the private key.
- A **Certificate Signing Request (CSR)** is built from that key pair:
  the public key, plus the identity being claimed (the hostname) -
  signed with the *private* key, to prove the requester genuinely holds
  it.
- That CSR - public key and identity only - is sent to the CA. The CA
  verifies the identity claim (for a public CA, that's the ACME
  challenge below) and, if satisfied, signs the public key - producing
  the certificate, which it hands back.
- **The private key never leaves the requester, at any point.** This is
  a deliberate security property, not an implementation detail: a CA
  that generated or received your private key could impersonate you, or
  expose it in transit - so the entire CSR process is designed to never
  need to send it at all.

## Self-signed certificates

A certificate where the subject and the issuer are the same entity - it
vouches for itself, with no separate authority involved at all.

- Made the same way as any certificate (see the CSR process above),
  except the key pair used to *sign* it is the same one being certified
  - there's no separate CA to send a CSR to.
- This is exactly what makes it different from a CA-signed certificate:
  nothing above it in the chain vouches for it, so nothing else trusts
  it automatically (see "Trust store" below) until it's manually
  imported somewhere.
- Commonly used to mint a **root CA certificate** for a private CA (see
  "Chain of trust" next) - the self-signed cert becomes the trust
  anchor everything else in that private CA is signed against, rather
  than being an end-user certificate itself.

## Chain of trust

A certificate isn't trusted on its own - it's trusted because of who
signed it.

- **Root CA** -> optional **intermediate CA** -> the actual **leaf
  certificate** a server presents. Each link is signed by the one above
  it.
- Root CAs are the anchors pre-installed in a trust store (below);
  everything else earns trust by chaining back up to one of those roots.

## Trust store

The list of root CA certificates a browser, OS, or device has already
decided to trust in advance.

- A certificate is trusted purely because it chains back to something
  already in this list - nothing about a certificate makes it
  inherently trustworthy on its own.
- **A self-signed CA isn't broken or insecure - it's just not in
  anyone's trust store yet.** Nothing is cryptographically different
  about it; it simply hasn't been vouched for by anything already
  trusted. Manually importing it into a trust store fixes exactly that,
  for that one device.

## ACME, and what Let's Encrypt actually is

How a certificate gets issued automatically, without a human doing it by
hand.

- **ACME** (Automatic Certificate Management Environment) is a protocol
  for proving you control a domain and getting a certificate issued for
  it, with no manual step.
- It proves ownership via a **challenge** - e.g. HTTP-01 (put a specific
  file at a specific URL on that domain) or DNS-01 (create a specific
  DNS TXT record). Only someone who genuinely controls the domain/DNS
  could satisfy it.
- **Let's Encrypt** is a free, automated, publicly trusted CA that
  issues certificates over ACME. Its root is already in virtually every
  OS/browser's trust store, so a certificate it issues is trusted
  everywhere immediately - no manual trust-store work needed, unlike a
  private/self-signed CA.
- Let's Encrypt certificates are deliberately short-lived (90 days) -
  specifically to force renewal to be automated, rather than relying on
  long-lived certificates that quietly go stale and get forgotten about.

## Certificate rotation

Replacing a certificate with a new one before the old one expires,
without changing what hostname it's for.

- The new certificate gets a fresh validity window (and often a new key
  pair too), but proves the exact same identity - nothing about *who*
  the server is changes, just which specific certificate proves it.
- **What happens client-side:** nothing, for a connection already in
  progress - TLS doesn't swap certificates mid-connection, so it just
  keeps using whichever one it originally negotiated until that
  connection closes. Only the *next new* connection picks up the rotated
  certificate, which happens automatically the moment a client connects
  again - no client-side action needed.

## The handshake, in one sentence

Before any actual data is exchanged, the client and server use the
server's certificate (and the private key only the real server holds) to
agree on a shared encryption key for that connection - that negotiation
is what turns plain HTTP into HTTPS.
