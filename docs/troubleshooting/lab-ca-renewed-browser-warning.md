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
