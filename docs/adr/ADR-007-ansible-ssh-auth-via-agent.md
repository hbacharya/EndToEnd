# ADR-007 SSH Authentication for Ansible (ssh-agent, Reusing the Existing Key)

## Context

The SSH private key Terraform's cloud-init already trusts on both QA VMs
(session 001) is passphrase-protected - a deliberate choice at the time to
reuse the existing key rather than mint a new one. That's fine for
interactive human logins, but Ansible (and plain `ssh`) block indefinitely
and silently in a non-interactive automation context, waiting on a
passphrase prompt that never arrives - discovered when the first
connectivity test from the WSL2 control node ([ADR-006](ADR-006-ansible-control-node-and-tooling-placement.md)) simply hung with no
error.

This is QA-specific, for the same reason as ADR-006: Ansible (and therefore
this SSH-auth question) is not used for LIVE at all.

## Decision

Unlock the existing key once per WSL2 session via `ssh-agent` bound to a
**fixed** socket path (`ssh-agent -a ~/.ssh/agent.sock`), rather than
creating a second, dedicated automation key. The passphrase is entered
directly by the operator in their own terminal - never through an AI
coding assistant, and never stored anywhere.

## Alternatives Considered

- **A separate, passphrase-less automation key**, used only by Ansible,
  added to both VMs' `authorized_keys`, with the original personal key left
  untouched for interactive use. Would give fully unattended automation -
  no recurring manual step. Rejected: it means a second real credential
  sitting unencrypted at rest on disk, with nothing protecting it if the
  laptop's disk were ever compromised. For a personal, single-user lab,
  one manual unlock per session was judged the better trade-off against
  that exposure.

## Consequences

Positive:
- Only one SSH key/credential to manage for this project, consistent with
  session 001's original choice to reuse rather than mint a new one.
- The key is never at rest in decrypted, passphrase-less form on disk.

Negative:
- Requires one manual, interactive `ssh-add` (typing the passphrase) at
  the start of every WSL2 session before Ansible or `ssh` commands will
  work - see [`docs/runbooks/qa-ansible.md`](../runbooks/qa-ansible.md#every-session-unlock-the-ssh-key), "Every session: unlock the
  SSH key." This step specifically cannot be scripted or performed by an
  AI coding assistant, by design - only the operator knows the passphrase.

## Status

Accepted
