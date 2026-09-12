[← Back to ADR index](README.md)

# ADR-007 SSH Authentication for Ansible (ssh-agent, Reusing the Existing Key)

## Context

Ansible needs SSH access to the QA VMs, and a trusted key is already
available. But the key is passphrase-protected, and Ansible cannot
supply the passphrase automatically.

## Decision

- Reuse the existing key - don't create a second one just for automation.
- Unlock it once per WSL2 session with `ssh-agent`, using a fixed socket
  path (`ssh-agent -a ~/.ssh/agent.sock`).
- The human types the passphrase directly into their own terminal -
  never through an AI coding assistant, and never saved anywhere.

## Alternatives Considered

- **A separate, passphrase-less automation key**, used only by Ansible
  and added to both VMs, leaving the original key untouched for
  interactive use. This would give fully unattended automation - no
  manual step each session. Rejected: it means a second real credential
  sitting unencrypted on disk, unprotected if the laptop were ever
  compromised. For a personal, single-user lab, one manual unlock per
  session was judged the better trade-off.

## Consequences

Positive:
- Only one SSH key to manage for this project.
- The key is never stored decrypted on disk.

Negative:
- Needs one manual `ssh-add` (typing the passphrase) at the start of
  every WSL2 session before Ansible or `ssh` will work. By design, this
  step can't be scripted or done by an AI coding assistant - only the
  human knows the passphrase.

## Status

Accepted
