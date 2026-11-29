[← Back to troubleshooting index](README.md)

# Browser stops trusting the `*.local` QA sites

## Symptom

`https://argocd-qa.local` worked before and now shows "Your connection is not private",
often right after starting the cluster again.

## Cause

The lab CA, `qa-lab-ca`, was renewed with a new key. It had no lifetime set, so it got
cert-manager's default of 90 days, and cert-manager creates a new key on renewal by
default. Windows still trusted the old CA.

## Confirm

In the browser's certificate viewer, compare the server certificate's **Authority Key
Identifier** with the **Subject Key Identifier** of the `qa-lab-ca` certificate in
Windows' trusted root store. If they differ, this is the problem.

## Fix

Import the current CA again, using step B under "Manual steps" in the
[QA Platform Ingress](../runbooks/qa-platform-ingress.md) runbook, then restart the
browser.

## Prevention

The CA `Certificate` now sets a 10-year `duration` and `rotationPolicy: Never`
(`infrastructure/helm/cert-manager-config/templates/ca-certificate.yaml`).

## Forcing the CA certificate renewal with `cmctl`

Adding a `duration` to a certificate that had none doesn't reissue it, so an existing
cluster keeps its 90-day CA until the next scheduled renewal. To apply the new lifetime
immediately, run these on `qa-control-plane`.

**1. Check that the settings reached the cluster:**

```bash
kubectl -n cert-manager get certificate qa-lab-ca -o jsonpath='{.spec.duration}  {.spec.privateKey.rotationPolicy}{"\n"}'
```

Expected: `87600h0m0s  Never`. Don't continue otherwise: renewing without `Never`
creates a new key.

**2. Renew with `cmctl`, cert-manager's command-line tool, then remove it:**

```bash
curl -fsSL -o cmctl https://github.com/cert-manager/cmctl/releases/latest/download/cmctl_linux_amd64
chmod +x cmctl
KUBECONFIG=/etc/rancher/k3s/k3s.yaml ./cmctl renew qa-lab-ca -n cert-manager
rm cmctl
```

**3. Confirm the new expiry, about 10 years ahead:**

```bash
kubectl -n cert-manager get certificate qa-lab-ca -o jsonpath='{.status.notAfter}{"\n"}'
```

**4. Import the new CA** as described under "Fix". Its Subject Key Identifier should
match the previous CA's, so existing site certificates stay valid.
