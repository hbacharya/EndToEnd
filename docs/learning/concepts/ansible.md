[← Back to learning index](../README.md)

# Ansible concepts

Ansible is an open-source configuration-management tool that automates
setting up and maintaining machines by running tasks over SSH, based on
what's declared in plain YAML files. This is a glossary of its core
concepts - how it connects to hosts, how it models work, and where the
common footguns are.

---

## How it works

A single run ties three pieces together: what to run, where to run it,
and how each change actually gets made.

- You write **playbooks**: YAML files listing **tasks**, each calling a
  **module** (install a package, copy a file, start a service).
- Ansible reads an **inventory** to know which hosts to target, connects
  to each over SSH, and runs the applicable tasks.
- Each module checks current state before acting, so re-running the same
  playbook only changes what's actually out of date.
- **What needs setting up beforehand:** Ansible itself only needs to be
  installed on the one machine running it (the **control node**), never
  on the targets. The targets just need to be SSH-reachable with a key
  Ansible can use, and have a Python interpreter present, since Ansible's
  modules are Python scripts copied over and executed remotely.

## Agentless, push-based configuration management

Ansible connects to target machines over plain SSH and runs tasks
directly - no daemon, no agent, nothing persistent installed on the
target.

- Contrasts with agent-based tools like Chef or Puppet, which run a
  persistent local process on each managed node that periodically checks
  in with a central server.
- Agentless means: nothing to install/maintain/secure on the targets
  themselves beyond a Python interpreter they already need anyway, and a
  target can be managed the moment it's SSH-reachable, with no bootstrap
  step of its own.

## The three building blocks

Every Ansible run combines three pieces: an inventory of hosts, roles
bundling the actual work, and a playbook describing what runs where.

### ▸ Inventory

A plain text file telling Ansible which machines it manages: **how to
reach each one**, and **how they're grouped** - so a playbook can target
them by name instead of hardcoding individual hosts everywhere.

- At its simplest, it's just a list of addresses, one per line - no
  names, no groups:
  ```ini
  192.168.1.201
  192.168.1.202
  ```
- In practice, hosts are given a friendly name and put into a **group** -
  a named set of hosts a playbook can target all at once, instead of
  listing individual hosts every time:
  ```ini
  # A group named "control_plane", with one host in it.
  # "qa-control-plane" is just a friendly name picked for this file;
  # ansible_host is the real address that name points to.
  [control_plane]
  qa-control-plane ansible_host=192.168.1.201

  # A second group, "workers", with one host in it.
  [workers]
  qa-worker ansible_host=192.168.1.202

  # A group of groups, using ":children" - it has no hosts of its
  # own, it just means "everything in control_plane plus everything
  # in workers." Useful when a playbook needs to target both at once.
  [k3s_cluster:children]
  control_plane
  workers
  ```
- This kind of plain file is a **static inventory** - the right fit for a
  small, fixed set of machines you already know the addresses of.
  **Dynamic inventory** (asking a cloud provider's API for the current
  list of machines instead of hardcoding it) exists for fleets that grow
  and shrink on their own, but isn't needed for a small, fixed setup like
  this.

### ▸ Role

A self-contained, reusable bundle of tasks for one job.

- Each role has its own folder holding the tasks that make it up; extra
  folders for things like config file templates or default variables are
  optional, added only if that role actually needs them.
- Example: a `web_server` role bundles everything needed to stand one up
  - install the package, then start the service - so a playbook can apply
  `web_server` as a single step, instead of repeating those same tasks
  inline for every host that needs a web server:
  ```yaml
  # roles/web_server/tasks/main.yml
  - name: Install nginx
    apt:
      name: nginx
      state: present

  - name: Start nginx
    systemd:
      name: nginx
      state: started
  ```
- **Common trip-up:** this is unrelated to RBAC roles (Admin/ReadOnlyUser)
  - same English word, different concept.

### ▸ Playbook

A YAML file mapping which roles apply to which inventory groups, in what
order.

- Each entry is a separate **play** - a pass over a (possibly different)
  set of hosts.
- Example, a playbook with two plays: a `common` role applied to every
  host first, then `web_server` applied to just the `workers` group:
  ```yaml
  - name: Prepare every host
    hosts: k3s_cluster
    roles:
      - common

  - name: Set up the workers as web servers
    hosts: workers
    roles:
      - web_server
  ```
- Multiple playbooks are common, kept separate so re-running one doesn't
  also re-touch state owned by another - e.g. keeping a cluster-bootstrap
  playbook (run rarely) separate from an app-bootstrap playbook (re-run
  far more often), so re-running the second one never re-touches OS
  packages the first one already handled.

## Running a playbook, and authenticating

Once an inventory, one or more roles, and a playbook exist, running it is
a single command.

- ```bash
  ansible-playbook -i inventory/hosts.ini playbook.yml
  ```
  runs the playbook against whichever hosts it targets from that
  inventory.
- **Authentication** is how Ansible logs into each target over SSH in the
  first place - a separate concern from `become` below, which escalates
  privileges *after* that connection is already made.
- It authenticates using the same connection details declared in the
  inventory: `ansible_user` (which account to SSH in as) and
  `ansible_ssh_private_key_file` (which private key proves who you are) -
  the same key-based login a plain `ssh user@host` would use, just
  applied automatically across every targeted host at once.
- Password-based SSH login works too, via `ansible_password` in the
  inventory or the `--ask-pass` flag - keys are just the more common,
  non-interactive choice for automation.
- **Prerequisite:** Ansible doesn't distribute keys itself - the public
  half of that key pair must already be listed in that account's
  `~/.ssh/authorized_keys` on every target beforehand (baked in at VM
  creation, or copied over manually with `ssh-copy-id`). By the time
  `ansible-playbook` runs, a plain `ssh -i <key> user@host` must already
  work with no password prompt.
- **`ssh-agent` solves a different problem:** if the private key itself
  is passphrase-protected, something has to unlock it before it can be
  used. `ssh-agent` holds the decrypted key in memory after unlocking it
  once, so Ansible (like plain `ssh`) can reuse it without re-prompting
  for the passphrase on every connection - it's still key-based auth
  underneath, just with the passphrase step cached.

## Idempotency

Ansible's core value proposition over a hand-written shell script:
running the same playbook twice should be a no-op the second time for
anything already in the desired state.

- Most built-in modules (`apt`, `systemd`, `copy`) are idempotent
  natively - they check current state before acting.
- Raw `command`/`shell` tasks aren't idempotent by default, so they need
  an explicit guard, typically a `stat` check first:
  ```yaml
  - name: Check if a tool is already installed
    stat:
      path: /usr/local/bin/some-tool
    register: tool_binary

  - name: Install the tool
    shell: ...
    when: not tool_binary.stat.exists
  ```
- **Common trip-up:** idempotency isn't automatic just because you're
  using Ansible - any raw `shell`/`command` task needs the same "check
  first, act only if needed" discipline a hand-written script would.

## Cross-host data: `hostvars` and `set_fact`

Facts registered on one host in an earlier play stay available to later
plays in the same run, addressable via
`hostvars['<hostname>']['<fact>']`.

- Typical use case: one host generates a value another host needs in
  order to join it (e.g. a cluster join token). The play targeting the
  first host reads that value and stores it with `set_fact`; a later play
  targeting a different host reads it back via
  `hostvars[groups['<group>'][0]]['<fact_name>']`.
- **Common trip-up:** this only works within a single
  `ansible-playbook` invocation - facts don't persist between separate
  runs.

## `become`

Ansible connects as an unprivileged user and elevates per-task with
`become: true` (sudo), rather than connecting as root directly.

- Least-privilege by default - only escalating for the specific tasks
  that actually need it (installing packages, writing to `/etc`, reading
  root-owned files).

## `command` vs `shell` vs dedicated modules

Three ways to run something imperative, in order of preference.

- A **dedicated module** (`apt`, `systemd`, `copy`, `stat`) - idempotent,
  structured, reports `changed` accurately. Always preferred when one
  exists.
- **`command`** - runs a binary directly. It does its own argument
  tokenization (like a shell would, via `shlex`) but never invokes an
  actual shell - no pipes, no redirects.
  - **Common trip-up:** quote characters typed in the YAML get consumed
    by that tokenization rather than reaching the program. For example, a
    jsonpath filter like `@.type=='Ready'` can silently lose its quotes
    this way and break.
- **`shell`** - actually invokes `/bin/sh`, so pipes/redirects/quoting
  work as expected, at the cost of losing `command`'s slightly-safer
  semantics. Typical use: install scripts that are themselves
  `curl | sh` pipelines.
