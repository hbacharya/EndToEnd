[← Back to learning index](../README.md)

# Ansible concepts

Notes from bootstrapping the QA k3s cluster (session 003) - see
[`docs/runbooks/qa-ansible.md`](../../runbooks/qa-ansible.md) for the
control-node setup this file describes, and
[`qa-k3s.md`](../../runbooks/qa-k3s.md) /
[`qa-argocd.md`](../../runbooks/qa-argocd.md) for the two playbooks that
build on it, and
[`docs/adr/ADR-006`](../../adr/ADR-006-ansible-control-node-and-helm-kubectl-placement.md) /
[`ADR-007`](../../adr/ADR-007-ansible-ssh-auth-via-agent.md) for why the
control node and SSH auth are set up the way they are.

---

## Agentless, push-based configuration management

Ansible connects to target machines over plain SSH and runs tasks
directly - no daemon, no agent, nothing persistent installed on the target
beyond a Python interpreter it already needs anyway. That's the core
architectural contrast with agent-based tools like Chef or Puppet, which
run a persistent local process on each managed node that periodically
checks in with a central server. Agentless means: nothing to
install/maintain/secure on the targets themselves, and a target can be
managed the moment it's SSH-reachable, with no bootstrap step of its own.

## The three building blocks, mapped to our files

**Inventory** - the list of target hosts, grouped by role.
`infrastructure/ansible/inventory/hosts.ini`:
```ini
[control_plane]
qa-control-plane ansible_host=192.168.1.201

[workers]
qa-worker ansible_host=192.168.1.202

[k3s_cluster:children]
control_plane
workers
```
A static file is the right choice here - two fixed lab IPs, not a fleet
that scales up/down (that's what *dynamic* inventory, pulling hosts from a
cloud API, is for).

**Playbook** - a YAML file mapping *which roles apply to which inventory
groups, in what order*. `infrastructure/ansible/k3s-cluster.yml` has three
plays: `common` on the whole `k3s_cluster` group, then `k3s_server` on
`control_plane` only, then `k3s_agent` on `workers` only - each play is a
separate pass over a (possibly different) set of hosts.

**Role** - a self-contained, reusable bundle of tasks for one job
(`roles/<name>/tasks/main.yml`, plus optional `templates/`, `defaults/`,
etc.). We have four: `common` (OS prep, shared by both node types),
`k3s_server`, `k3s_agent` (the two halves of forming the cluster), and
`argocd_bootstrap`. Worth noting this "role" has nothing to do with RBAC
roles (Admin/ReadOnlyUser) - same English word, unrelated concept; Chef
deliberately calls its equivalent a "cookbook" partly to avoid this exact
confusion.

## Idempotency

Ansible's core value proposition over a hand-written shell script: running
the same playbook twice should be a no-op the second time for anything
already in the desired state. Most built-in modules (`apt`, `systemd`,
`copy`) are idempotent natively - they check current state before acting.
Our own `command`/`shell` tasks (installing k3s, installing Helm) aren't
idempotent by default, so we guard them explicitly with a `stat` check
first:
```yaml
- name: Check if k3s is already installed
  stat:
    path: /usr/local/bin/k3s
  register: k3s_binary

- name: Install k3s in server mode
  shell: ...
  when: not k3s_binary.stat.exists
```
Worth remembering generally: idempotency isn't automatic just because
you're using Ansible - any raw `shell`/`command` task needs the same
"check first, act only if needed" discipline a bash script would.

## Cross-host data: `hostvars` and `set_fact`

A real problem this project hit: the worker needs the *control-plane's*
k3s join token, but each play only has direct access to the hosts it
targets. Ansible's fix is that facts registered on one host in an earlier
play stay available to *later* plays in the same run, addressable via
`hostvars['<hostname>']['<fact>']`. Our `k3s_server` role reads the token
file and `set_fact`s it; the `k3s_agent` role then reads it back via
`hostvars[groups['control_plane'][0]]['k3s_node_token']`. This only works
within a single `ansible-playbook` invocation - facts don't persist
between separate runs.

## `become`

Ansible connects as an unprivileged user (`ubuntu`) and elevates
per-task with `become: true` (sudo) rather than connecting as root
directly - least-privilege by default, only escalating for the specific
tasks that actually need it (installing packages, writing to `/etc`,
reading root-owned files).

## `command` vs `shell` vs dedicated modules

Three ways to run something imperative, in order of preference:
- A dedicated module (`apt`, `systemd`, `copy`, `stat`) - idempotent,
  structured, reports `changed` accurately. Always preferred when one
  exists.
- `command` - runs a binary directly. It **does its own argument
  tokenization** (like a shell would, via `shlex`) but never invokes an
  actual shell - no pipes, no redirects, and (the gotcha we actually hit)
  quote characters typed in the YAML get consumed by that tokenization
  rather than reaching the program. A jsonpath filter like
  `@.type=='Ready'` silently lost its quotes this way and broke.
- `shell` - actually invokes `/bin/sh`, so pipes/redirects/quoting work as
  expected, at the cost of losing `command`'s slightly-safer semantics. We
  use this for the k3s/Helm install scripts, which are themselves
  `curl | sh` pipelines.

## Mapped onto this project

- `infrastructure/ansible/ansible.cfg` - inventory path, default remote
  user/key, SSH pipelining.
- `infrastructure/ansible/inventory/hosts.ini` - the two QA hosts.
- `infrastructure/ansible/roles/{common,k3s_server,k3s_agent,argocd_bootstrap}/tasks/main.yml` -
  the actual work.
- `infrastructure/ansible/k3s-cluster.yml`, `argocd-bootstrap.yml` - the
  two playbooks, kept separate so re-running the ArgoCD bootstrap doesn't
  also re-touch OS packages on every run.
- Where Ansible itself runs from (WSL2 Ubuntu, not the cluster nodes) and
  how it authenticates (`ssh-agent`, reusing an existing
  passphrase-protected key) are decisions, not concepts - see
  [`docs/adr/ADR-006`](../../adr/ADR-006-ansible-control-node-and-helm-kubectl-placement.md)
  and [`ADR-007`](../../adr/ADR-007-ansible-ssh-auth-via-agent.md).
