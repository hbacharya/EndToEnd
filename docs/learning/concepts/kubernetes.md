[← Back to learning index](../README.md)

# Kubernetes concepts

A glossary of core Kubernetes object-model concepts - the cluster's own
building blocks, as distinct from the tools (k3s, Helm, ArgoCD) that
manage a cluster.

---

## Node

A single machine (VM or bare metal) that's part of the cluster and can
run Pods.

- `kubectl get nodes` lists them, with a `Ready` status per node meaning
  its kubelet is healthy and able to accept Pods.

## Workload

Kubernetes' umbrella term for anything that runs and manages Pods - as
distinct from Service/Ingress (networking), Namespace (organization), or
Taint/toleration (scheduling).

- A **replica** is one of the identical Pod copies a ReplicaSet/Deployment/
  StatefulSet is told to keep running (`spec.replicas: 3` means "keep 3
  running at all times").

## Types of Workloads

The specific kinds of Workload objects - each solving a different problem.

### ▸ Pod

The smallest deployable unit in Kubernetes - one or more containers that
share networking/storage and are always scheduled together onto the same
Node.

- `kind: Pod`
- Every workload eventually comes down to Pods, whether created directly
  (rare) or, almost always, via a higher-level controller (Deployment,
  StatefulSet, Job) that manages a set of them.
- A **container** is a running instance of an **image** (a packaged,
  immutable template of an app and everything it needs to run).
- Example: one running instance of the `checkout` app - the actual unit
  Kubernetes schedules onto a Node and runs.

### ▸ ReplicaSet

Keeps a fixed number of identical Pod copies running at all times.

- `kind: ReplicaSet`
- Uses the same **label selector** mechanism as a Service - it watches
  for Pods matching its selector, and its whole job is keeping the count
  of matching Pods equal to `spec.replicas`.
- Constantly reconciles: if a Pod is deleted, crashes, or its Node fails,
  the count drops below the desired number, and the ReplicaSet creates a
  replacement automatically.
- Uses a **Pod template** (embedded in its own spec) as the blueprint for
  any new Pod it needs to create.
- Rarely created directly - almost always managed for you by a
  Deployment, the next layer up.
- Example: keeping 3 identical `checkout` Pods running at all times,
  replacing any that crash or get rescheduled.

### ▸ Deployment (the Kubernetes object, not the general term)

Manages one or more ReplicaSets underneath, adding rolling updates on top
of what ReplicaSet alone provides.

- `kind: Deployment`
- Doesn't manage Pods directly - it manages a ReplicaSet, which in turn
  manages the actual Pods. That extra layer is what makes rolling updates
  possible.
- **Rolling update:** deploying a new version creates a *new* ReplicaSet
  at that version and gradually scales it up while scaling the *old*
  ReplicaSet down - Pods are replaced a few at a time, not all at once,
  so the app stays available throughout.
  - `maxSurge` controls how many *extra* Pods (above the desired count)
    are allowed to exist temporarily during the rollout.
  - `maxUnavailable` controls how many Pods are allowed to be down at
    once while the update is in progress.
  - Each new Pod must pass its **Readiness** probe before the rollout
    proceeds to replace the next one - a broken new version naturally
    stalls the rollout partway through, instead of taking everything
    down at once.
  - `kubectl rollout status` watches a rollout in progress;
    `kubectl rollout undo` reverses it back to the previous ReplicaSet.
- Old ReplicaSets aren't deleted after a rollout - they're kept (scaled
  to 0), so rolling back can quickly scale the previous version back up
  instead of rebuilding it from scratch.
- The controller you almost always use directly for a normal, long-running
  application (e.g. `kubectl create deployment`, or a Helm chart's
  `Deployment` template).
- Example: deploying a new version of the `checkout` app with zero
  downtime - a rolling update replaces old Pods with new ones a few at a
  time instead of all at once.

### ▸ StatefulSet

Like a Deployment, but for Pods that need a stable identity and/or
storage - each replica gets a fixed, predictable name (e.g.
`checkout-db-0`, `-1`, `-2`, as seen in the Headless Services example
below) and its own persistent volume that follows it across rescheduling.

- `kind: StatefulSet`
- **Predictable names, not random ones.** A Deployment's Pods get random
  suffixes (`checkout-7f8d9-x2k4p`); a StatefulSet's are numbered and
  stable (`checkout-db-0`, `-1`, `-2`), reused across restarts rather than
  replaced with new names.
- **Ordered creation/scaling/deletion.** Pods come up one at a time, in
  order (`-0` before `-1` before `-2`), not all at once like a
  Deployment - useful when replicas depend on each other existing first
  (e.g. a database primary before its replicas join).
- **Stable, per-replica storage.** Each numbered replica gets its own
  PersistentVolumeClaim that follows *that specific replica* across
  rescheduling - `-1` always reattaches to `-1`'s own volume, never
  accidentally picks up `-2`'s data.
- Typically paired with a **Headless Service** (covered above) so each
  replica also gets its own stable DNS hostname, not just a stable name.
- Typical use: databases, message queues, or anything else where
  individual replicas have distinct identity/state, unlike an ordinary
  stateless web app where any replica can serve any request.
- Example: a 3-node `checkout-db` database cluster, where each node needs
  to keep its own identity and disk across restarts (the same
  `checkout-db-0`/`-1`/`-2` example from Headless Services above).

### ▸ DaemonSet

Runs exactly one Pod per Node (or per matching subset of Nodes),
automatically adding or removing that Pod as Nodes join or leave the
cluster.

- `kind: DaemonSet`
- **The replica count isn't something you set** - unlike a
  ReplicaSet/Deployment's `spec.replicas`, a DaemonSet's Pod count is
  simply however many matching Nodes currently exist. Add a Node, it
  automatically gets a copy; remove a Node, that copy goes with it.
- Typical use: Node-level agents that need to run *everywhere* - log
  collectors, monitoring/metrics agents, CNI network plugins, storage
  daemons.
- Often deliberately **tolerates** the control-plane taint (see "Taint
  and toleration" below) even though ordinary workload Pods don't -
  a log collector or CNI plugin usually needs to run on every Node,
  control-plane included, not just the worker Nodes.
- Example: running a log-collection agent (e.g. Fluentd) on every Node,
  so logs from every workload get shipped somewhere central automatically.

### ▸ Job

A controller for **run-to-completion** work, unlike a Deployment/Pod,
which is meant to keep running indefinitely.

- `kind: Job`
- A Job's Pod is expected to finish and exit - `Succeeded` is its healthy
  end state, not `Running`.
- This distinction matters for waits/health checks: a `Succeeded` Job Pod
  will never become "Ready" again - it's supposed to have already
  exited - so a blanket `kubectl wait --for=condition=Ready pods --all`
  fails on it even when everything is actually healthy.
- **When it runs:** immediately, the moment the Job object is created -
  there's no built-in schedule or trigger, it's not waiting for anything.
  (For a schedule, see CronJob below.)
- **Retries on failure:** if a Pod fails, the Job controller creates a
  new one to retry, up to `spec.backoffLimit` (default 6) attempts before
  giving up and marking the whole Job `Failed`.
- **Parallel work:** `spec.completions` sets how many successful runs are
  needed overall; `spec.parallelism` sets how many Pods can run at once -
  together they control fan-out for batch/parallelizable work.
- Doesn't clean up after itself by default - the Job and its Pod(s) stick
  around after finishing (useful for inspecting logs/exit status) unless
  `ttlSecondsAfterFinished` is set to auto-delete them after a delay.
- Example: a one-off database migration - run once when deploying a new
  schema version, then exit; it doesn't need to keep running afterward.

### ▸ CronJob

Creates a new **Job** on a recurring schedule, rather than being
run-to-completion work itself.

- `kind: CronJob`
- Scheduled with standard cron syntax (`spec.schedule`, e.g. `0 2 * * *`
  for "every day at 2am").
- Each scheduled run creates a **brand-new Job object**, which then
  creates its own Pod(s) exactly like a plain Job above - not the same
  Job object reused repeatedly.
- `spec.concurrencyPolicy` decides what happens if a previous run is
  still going when the next scheduled time arrives: `Allow` (default,
  run both), `Forbid` (skip the new one), or `Replace` (cancel the old
  one, start the new one).
- `spec.successfulJobsHistoryLimit`/`failedJobsHistoryLimit` control how
  many old Job objects are kept around for inspection before being
  cleaned up.
- Example: a nightly database backup - back it up every night at 2am
  without anyone manually running it each time.

### ▸ Choosing the right workload type

A quick decision guide, given what each type above actually solves:

- Long-running, stateless, any replica is interchangeable -> **Deployment**
- Long-running, but each replica needs its own stable identity/storage
  -> **StatefulSet**
- Needs to run on every Node (agents, log collectors, CNI plugins)
  -> **DaemonSet**
- Run-to-completion, one-off -> **Job**
- Run-to-completion, on a recurring schedule -> **CronJob**
- Managing a ReplicaSet or a single Pod directly (`kind: Pod` or
  `kind: ReplicaSet`) -> almost never; let Deployment/StatefulSet manage
  that layer for you instead.

## Service

Solves a simple problem: Pods are disposable - created, destroyed, and
rescheduled, getting a new IP each time - so a Service gives them a
*stable* network identity (a fixed IP and DNS name) instead.

- A Service is connected to its Pods using a **label selector** - two
  independent, matching declarations: the **label** is set on the
  **Pod** side (`metadata.labels`, e.g. `app: checkout`), and the
  **selector** is set on the **Service** side, saying which labels to
  look for. Neither side knows or declares anything about the other.
- A **label selector** is just a key/value filter (e.g. `app: checkout`)
  - the Service doesn't name specific Pods, it says "route to whatever's
  currently tagged with these labels." Any Pod created, deleted, or
  replaced with that same label is automatically picked up or dropped,
  with nothing else needing to be updated.
  - Matches on **labels** only, not Pod names or any other field - any
    key/value pair works, `app: checkout` is just a common convention.
- **Never a 1:1 relationship.** A Service can match 0, 1, or many Pods.
- A Service **exposes** the Pods behind it (there's even a
  `kubectl expose` command) - how widely depends on the type: ClusterIP
  exposes it only inside the cluster, NodePort/LoadBalancer expose it
  outside too.
- Not HTTP/HTTPS-specific - a Service works at the TCP/UDP level (Layer
  4), just forwarding whatever's sent to a port, with no awareness of the
  protocol riding on top. It's just as commonly used to front a database
  or gRPC service as a web app. HTTP/HTTPS-aware routing (hostnames,
  paths) is Ingress's job instead (Layer 7).

### ▸ Common trip-up: a Service is not automatic

A Service is never created automatically alongside a Pod - it's a
separate object you create yourself, one that watches for Pods matching a
label selector.

- Plenty of Pods have no Service at all.
- Analogy: a Pod is an employee; a Service is a shared phone extension
  ("dial 100 for Support") that always reaches whoever currently holds
  that role. Hiring someone doesn't create the extension - someone has to
  set that up separately.

Three types, each building on the one before:

### ▸ ClusterIP

The default Service type if none is specified - reachable **only** from
inside the cluster, at a stable **internal-only** IP, never exposed
outside it directly.

- Typical use: backend-to-backend communication between workloads, or as
  the target behind an Ingress (as in the Ingress example below).
- Example: a `checkout` Service (ClusterIP) lets `frontend` Pods reach
  `checkout` Pods at a stable address like
  `checkout.default.svc.cluster.local`, without ever needing to know any
  individual Pod's own IP.

#### ▹ DNS name

The pattern is fixed:
```
<service-name>.<namespace>.svc.<cluster-domain>
checkout.default.svc.cluster.local
```
- `checkout` - the Service's name, whatever you set in `metadata.name`
  when creating it.
- `default` - the Namespace it lives in, whatever you set (or `default`
  if you didn't specify one).
- `svc` - a literal, fixed part of the convention (marks it as a Service
  record, as opposed to other DNS record types Kubernetes generates).
- `cluster.local` - the cluster's DNS domain, a cluster-wide setting
  configured once by whoever set up the cluster (rarely changed from the
  default).

CoreDNS (the cluster's **internal-only** DNS server) creates this record
automatically the moment the Service exists - **it only resolves inside
the cluster; nothing outside can look it up or use it.**

#### ▹ IP assignment

The ClusterIP itself is a virtual address, assigned automatically the
moment the Service is created.

- **Who assigns it:** the Kubernetes API server's built-in IP allocator
  picks an unused address from the cluster's configured **Service CIDR
  range** (a block reserved at cluster creation, separate from the Pod
  network and Node network). You can request a specific address yourself
  via `spec.clusterIP` in the manifest, and Kubernetes uses it if it's
  free and within range - otherwise it auto-assigns.
- **It's a virtual IP - nothing is actually listening on it.**
  `kube-proxy` (or an eBPF-based equivalent like Cilium) installs rules on
  every Node that intercept traffic sent to that IP and redirect it to
  one of the matching Pods' real IPs. This is also why a ClusterIP stays
  reachable even as the Pods behind it come and go - the redirect rules
  update, the IP itself never changes.

#### ▹ Multiple replicas

If multiple replica Pods match, one request goes to only **one** of them
at a time - never all of them - picked by an internal load-balancing
algorithm.

- **This happens for every Service type, not just "LoadBalancer."** It's
  a separate, unrelated concept that just shares the same word:
  - This internal balancing (`kube-proxy` spreading requests across
    matching Pods) happens automatically for *any* Service - ClusterIP,
    NodePort, or LoadBalancer - the moment more than one Pod matches.
  - The **LoadBalancer** *type* only adds an external entry point into
    the cluster (a cloud provider handing out a public IP) - it doesn't
    replace or change this internal mechanism, it just sits in front of
    it: external LB -> NodePort -> the same internal Pod-selection above.
  - So a plain ClusterIP with 3 replicas already load-balances between
    them - no LoadBalancer type involved at all.
  - The actual routing mechanism behind this (EndpointSlice, `kube-proxy`)
    has its own section below, since it applies equally to every Service
    type covered here - see "Service Routing Internals."

#### ▹ Headless Services

Setting `spec.clusterIP: None` opts out of getting a virtual IP entirely.

- DNS then returns the individual Pod IPs directly instead of one stable
  address.
- Useful when a client needs to reach a *specific* Pod (e.g. each replica
  of a StatefulSet) rather than "any one of them."
- **With multiple replicas:** DNS returns *all* matching Pod IPs (multiple
  records under the same name) instead of a single IP. The calling
  application gets the full list and picks which one to connect to
  itself - there's no `kube-proxy` silently choosing one for you the way
  there is with a normal ClusterIP.
- Example: a headless `checkout-db` Service backs a 3-replica
  StatefulSet. Looking up `checkout-db.default.svc.cluster.local` returns
  all three Pod IPs directly (instead of one shared address). Each
  replica also gets its own stable per-Pod hostname -
  `checkout-db-0.checkout-db.default.svc.cluster.local`,
  `checkout-db-1...`, `checkout-db-2...` - so an application that always
  needs to write to the primary replica specifically can address
  `checkout-db-0` by name, rather than being routed to a random one.

### ▸ NodePort

Everything ClusterIP does, plus opens a fixed port (from a default range
like 30000-32767) on *every* Node's own IP.

- Reachable from outside the cluster by hitting `<any-node-ip>:<nodePort>`
  - no extra infrastructure needed, but not a clean single entry point:
  every Node exposes it, and the port number itself is unfriendly for
  real-world use.
- Often more of a building block than an end state - it's what
  LoadBalancer-type Services are typically implemented on top of
  underneath.
- **Creating a NodePort Service still creates a ClusterIP too** - it's
  one Service object, not two. The ClusterIP (and its DNS name) keep
  working for internal traffic exactly as before; NodePort just adds a
  second, external entry point into that same set of Pods. (The only way
  to *not* get a ClusterIP is to explicitly opt out with
  `spec.clusterIP: None`.) One `type` field gets you both, declared once:
  ```yaml
  spec:
    type: NodePort
    selector:
      app: checkout
    ports:
      - port: 80          # the ClusterIP's port
        targetPort: 8080  # the container's port
        nodePort: 30080   # optional - omit it and Kubernetes picks one for you
  ```

#### ▹ Example: `checkout` with 3 replicas across 2 Nodes

Setup - 3 replica Pods, each on container port `8080` (all addresses
below are **Pod IPs**, not ClusterIPs - one per Pod instance, from the
Pod network, not the shared Service address):
- `checkout-pod-1` -> Pod IP `10.0.1.5:8080`
- `checkout-pod-2` -> Pod IP `10.0.1.6:8080`
- `checkout-pod-3` -> Pod IP `10.0.1.7:8080`

And 2 Nodes (Node IPs, a third, separate address range):
- Node A -> `192.168.1.201`
- Node B -> `192.168.1.202`

Plus the Service's own ClusterIP (a fourth, distinct address, already
assigned before NodePort was ever added):
- `checkout` ClusterIP -> `10.96.0.55` (`checkout.default.svc.cluster.local`)

Exposing `checkout` as NodePort assigns **one** port for the whole
Service - say `30080`. What that actually does:

1. Port `30080` opens on **both** Node A and Node B -
   `192.168.1.201:30080` and `192.168.1.202:30080` both become entry
   points for this same Service. Identical port everywhere, not one per
   Pod or per Node.
2. Your laptop hits `192.168.1.201:30080`. `kube-proxy` on Node A
   intercepts it and forwards it to one of the 3 Pod IPs - say
   `checkout-pod-2` (`10.0.1.6:8080`).
3. A later, separate request to that same `192.168.1.201:30080` might go
   to `checkout-pod-1` instead - the port never changes, only which Pod
   handles each request changes, the same load-balancing ClusterIP
   already does underneath.
4. It also works via Node B: hitting `192.168.1.202:30080` reaches one of
   the same 3 Pods too, even though Node B might not be running any
   `checkout` Pod itself - `kube-proxy` forwards it over the cluster
   network to whichever Node actually has one.

So there is exactly **one** port (`30080`) for the entire Service,
whether it has 1 replica or 30 - never "Pod 1 gets `30080`, Pod 2 gets
`30081`." All replicas share that one port, reached through any Node's
IP - and the ClusterIP above keeps working for `frontend` Pods
internally the entire time, unaffected.

### ▸ LoadBalancer

Everything NodePort does, plus one dedicated external **IP** that any
external client can use directly.

- LoadBalancer gives you an **IP address** (e.g. `203.0.113.10`). You may
  separately assign it a real domain name (like `myapp.com`) through your
  own domain registrar, so external clients can reach the application by
  that name instead of the raw IP.
- On a real cloud (AWS/GCP/Azure), the cloud provider's own controller
  provisions this IP automatically.
- On bare-metal/VMs there's no cloud provider to do this - k3s ships its
  own lightweight fulfiller (ServiceLB) for this gap, and **MetalLB** is
  the more full-featured alternative.
- **Health checking** works differently depending on which of the above
  is providing the IP:
  - **MetalLB** doesn't probe your app itself - it just elects a healthy
    Node to own the external IP, based on Node/Pod readiness from the
    Kubernetes API. Actual per-Pod routing still relies on the same
    Readiness-probe mechanism as plain NodePort.
  - **A real cloud LB** (AWS ELB/NLB/ALB) actively health-checks backends
    itself. Which endpoint it checks is configurable (`/health`,
    `/index.html`, or anything else) - a dedicated lightweight one is the
    usual choice.

### ▸ `port`, `targetPort`, and `nodePort`

Three different ports, each representing a different hop across the
three types above - a common trip-up. Example, for `checkout`:
```yaml
ports:
  - port: 80          # 1. Service's own port (ClusterIP)
    targetPort: 8080   # 2. your application's own listening port
    nodePort: 30080     # 3. Node's port (external, NodePort/LoadBalancer only)
```

- **`port`** - the port on the Service's **ClusterIP** that other things
  inside the cluster connect to. `frontend` Pods reach `checkout` at
  `checkout:80` (or `checkout.default.svc.cluster.local:80`) - any client
  of the ClusterIP must use this same port (`80`), not `targetPort`. This
  number is arbitrary - it doesn't need to match anything about the
  container.
- **`targetPort`** - **your application's own port** - whatever port your
  code actually binds to/listens on inside the container (here, `8080`,
  e.g. `app.listen(8080)` or a Dockerfile `EXPOSE 8080`). Unlike `port`,
  this one isn't arbitrary - it must match what the app really binds to,
  or nothing arrives. Omit it and it defaults to the same value as
  `port`.
- **`nodePort`** - the port opened on **every Node's real IP**, for
  reaching it from outside the cluster. Only exists for
  `type: NodePort`/`LoadBalancer`. Omit it and Kubernetes auto-picks one
  from the 30000-32767 range.

Traffic strings all three together, one hop at a time:
```
external client -> <node-ip>:30080 (nodePort)
                 -> checkout ClusterIP:80 (port)
                 -> checkout-pod:8080 (targetPort)
```
Internal-only traffic just skips the first hop, going straight from
`ClusterIP:80` to `Pod:8080`.

- **Multiple ports on the same Pods:** `spec.ports` is a list, not a
  single entry - a Service can expose several `port`/`targetPort` pairs
  at once for the same Pods (e.g. `80` -> app on `8080`, `9090` ->
  metrics on `9090`), each needing its own `name` once there's more than
  one.

## Ingress

A single entry point for external traffic into the cluster - it routes
incoming requests to different backend Services based on hostname/path
rules, typically also terminating TLS.

- A separate object that sits *on top of* Services: Ingress -> Service ->
  Pods, each solving a different problem:
  - **Ingress** - external routing/TLS termination: the single entry
    point clients hit from outside.
  - **Service** - stable internal addressing: a fixed way to reach a
    changing set of Pods.
  - **Pods** - the actual workload: where the application code runs.
- Needs an Ingress *controller* actually running to do anything
  (ingress-nginx, Traefik, etc.).
- Example: 3 separate apps - `checkout`, `cart`, `users` - each need to
  be reachable from outside.
  - **Without Ingress**, each needs its own `LoadBalancer` Service: 3
    external IPs, 3 TLS certificates to manage.
  - **With Ingress**, one shared entry point (one IP, one certificate)
    routes by path to all three, each still just a `checkout`/`cart`/
    `users` **ClusterIP** Service underneath:
    ```
    shop.example.com/checkout  -> checkout Service (ClusterIP)
    shop.example.com/cart      -> cart Service (ClusterIP)
    shop.example.com/users     -> users Service (ClusterIP)
    ```
- **Ingress and LoadBalancer combine, they don't compete** - Ingress
  usually sits *behind* one LoadBalancer, not instead of it:
  ```
  external client -> LoadBalancer Service (one IP; selector matches multiple Pods, same as ClusterIP)
                   -> Ingress controller (reads hostname/path)
                   -> matching backend Service (ClusterIP)
  ```
  On bare-metal/VMs (no cloud provider), **MetalLB** is a common way to
  provide that LoadBalancer IP, with **ingress-nginx** as a common choice
  of Ingress controller doing the actual hostname/path routing behind it.

## Service Routing Internals

How a packet sent to a Service's ClusterIP actually finds its way to a
real Pod - the mechanism underneath every Service type covered above
(ClusterIP, NodePort, and LoadBalancer all rely on this equally).

- Kubernetes continuously watches which Pods currently match a Service's
  selector *and* are `Ready`, and records their individual Pod IP:port
  pairs in an **EndpointSlice** object - the real, live list `kube-proxy`
  reads from (it updates automatically as Pods come and go, with no
  manual step involved).
- `kube-proxy` turns that list into rules on every Node - traditionally
  **iptables** rules, or the newer, more scalable **IPVS** mode. Either
  way, a packet sent to the ClusterIP gets its destination address
  rewritten (DNAT) to one of the real Pod IPs from that list - this
  happens at the kernel level, not by a proxy process handling every
  packet itself.
- That backend choice is made once, **per connection** (at connection
  setup), not per packet - so all traffic within one TCP connection
  sticks to the same Pod for its lifetime. A *new*, separate connection
  may land on a different Pod.
- Example, continuing `checkout`: the EndpointSlice tracks
  `10.0.1.5:8080`, `10.0.1.6:8080`, `10.0.1.7:8080`; the installed rule
  is effectively "packets to `10.96.0.55:80` get rewritten to one of
  those three," chosen fresh for each new connection.

## Storage

How a Pod gets disk space that isn't tied to its own ephemeral, throwaway
filesystem.

- By default, a container's own filesystem is **ephemeral** - anything
  written there is lost the moment that container is replaced (a crash,
  a rolling update, rescheduling to a new Node).
- A **volume** is how a Pod gets storage that survives beyond that,
  mounted into one or more of its containers.

### ▸ PersistentVolume (PV)

A piece of real storage in the cluster (a network disk, a cloud block
volume, a local disk, etc.), existing as its own independent object.

- `kind: PersistentVolume`
- Its lifecycle is independent of any Pod - a Pod can be deleted and
  recreated many times while the same PV, and its data, persists
  untouched.

### ▸ PersistentVolumeClaim (PVC)

A *request* for storage - a Pod doesn't use a PersistentVolume directly,
it references a PVC, which then gets matched ("bound") to an actual PV
that satisfies it.

- `kind: PersistentVolumeClaim`
- This indirection is what lets a StatefulSet give each replica its own
  stable, private storage - `checkout-db-0` binds to its own PVC/PV,
  `checkout-db-1` to a different one (the same mechanism referenced in
  the StatefulSet section above).
- Example: a Pod references a PVC named `checkout-db-0-data` requesting
  `10Gi`. Kubernetes finds or dynamically creates (see StorageClass
  below) a PV that satisfies that, binds the two together, and the Pod
  mounts it as a normal directory - whatever the app writes there
  persists across Pod restarts, since it's backed by the real PV, not
  the container's own throwaway filesystem.

### ▸ StorageClass

Automates PV creation, rather than requiring an administrator to
pre-create PVs by hand.

- `kind: StorageClass`
- Tells Kubernetes *how* to dynamically provision a new PV on demand
  whenever a PVC requests one (which backend, what type of disk, etc.).
- This "dynamic provisioning" is the common, automated way storage
  actually gets created in most real clusters, as opposed to manually
  pre-creating a fixed pool of PVs ahead of time ("static provisioning").

## ConfigMap & Secret

How an app gets its configuration and sensitive values injected, without
baking them into the image.

### ▸ ConfigMap

Holds non-sensitive configuration as plain key/value pairs (or whole
config files) - e.g. a feature flag, a log level, an API base URL.

- `kind: ConfigMap`
- Injected into a Pod one of two ways: as **environment variables**, or
  as **mounted files** in a volume - the Pod's own spec decides which.
- Example: a ConfigMap holding `LOG_LEVEL: info` gets injected as an env
  var into the `checkout` container, so the app reads its log level from
  the environment instead of a hardcoded value.

### ▸ Secret

The same mechanism as a ConfigMap, but for sensitive values - passwords,
API keys, TLS certificates.

- `kind: Secret`
- Same injection options as ConfigMap (env vars or mounted files).
- **Not encrypted by default - a common misconception.** A Secret is
  only base64-*encoded*, not encrypted - anyone with API access to read
  it can trivially decode it. Real protection needs additional measures
  (encryption at rest configured on the cluster, RBAC restricting who can
  read Secrets, or an external secrets manager).
- Example: a Secret holding the `checkout-db` password gets mounted into
  the `checkout` Pod, so the database password doesn't need to be
  hardcoded in a ConfigMap or the image itself.

## Namespace

A logical partition within one cluster - a way to group and isolate
resources (by team, environment, or component) without needing separate
clusters.

- Example: `kube-system` (core cluster components like CoreDNS) and
  `argocd` (ArgoCD's own components) are both just Namespaces like any
  other.

## Node placement: Taint/Toleration and Affinity/Anti-affinity

Two separate mechanisms that both influence which Node a Pod ends up
running on, from opposite directions.

### ▸ Taint and toleration

Controls whether a given Pod is allowed to run on a given Node - a taint
on the Node blocks the scheduler from placing Pods there, unless the Pod
explicitly tolerates it.

- A **taint** is set on a **Node**: "don't schedule Pods here unless they
  specifically tolerate this." This is the mechanism that keeps ordinary
  workload Pods off control-plane nodes by default
  (`node-role.kubernetes.io/control-plane:NoSchedule`).
- A **toleration** is set on a **Pod**: "I'm allowed to run on that Node
  anyway." Without a matching toleration, the scheduler simply won't
  place that Pod on the tainted Node.

### ▸ Affinity and Anti-affinity

The complementary mechanism, declared from the opposite side - instead of
a Node repelling Pods, a Pod expresses its own preference or requirement
about where it wants (or doesn't want) to run.

- **Node affinity** - a Pod says "I want/require a Node with these
  labels" (e.g. a specific disk type, availability zone). The inverse
  direction of a taint: this is declared on the Pod, targeting Node
  labels, rather than a Node repelling Pods.
- **Pod affinity** - a Pod says "run me near Pods matching these labels"
  - e.g. co-locating a cache next to the app that uses it, for low
  latency.
- **Pod anti-affinity** - the opposite: "don't run me on the same Node as
  Pods matching these labels" - commonly used to spread replicas of the
  same app across different Nodes, so a single Node failure doesn't take
  all of them out at once.
- **Required vs. preferred:** each comes in two strengths -
  `requiredDuringSchedulingIgnoredDuringExecution` (a hard rule - won't
  schedule at all if it can't be satisfied) and
  `preferredDuringSchedulingIgnoredDuringExecution` (a soft preference -
  scheduled anyway if it can't be satisfied).
- Example: spreading 3 `checkout` replicas across 3 different Nodes via
  Pod anti-affinity on `app: checkout`, so one Node going down doesn't
  take out all 3 replicas at once.

## Resource requests, limits, and autoscaling

How much CPU/memory a Pod gets, and how many replicas exist, can both be
tuned - one per-Pod, the other across the whole set.

### ▸ Resource requests and limits

Per-container CPU/memory declarations that shape how the scheduler places
a Pod and how the runtime enforces its ceiling.

- A **request** is what the scheduler reserves/guarantees when placing
  the Pod on a Node - affects scheduling, not a hard cap.
- A **limit** is the hard ceiling the container gets killed/throttled for
  exceeding.
- Setting these deliberately (rather than accepting a chart's defaults)
  is how a workload gets fit onto a resource-constrained Node.

### ▸ Horizontal Pod Autoscaler (HPA)

Automatically adjusts the **number of replicas** based on observed load -
"horizontal" scaling (more/fewer Pods), as opposed to requests/limits
above, which shape the size of *one* Pod ("vertical").

- `kind: HorizontalPodAutoscaler` - a real, separate object, not a field
  on a Deployment.
- Targets a Deployment/ReplicaSet/StatefulSet, watches a metric (commonly
  CPU or memory utilization, or a custom metric), and adjusts that
  target's `spec.replicas` up or down to keep the metric near a
  configured target (e.g. "keep average CPU around 50%").
- **Relies on the resource requests above.** A CPU/memory percentage
  target is measured relative to a Pod's `resources.requests` - a Pod
  with no request set gives HPA nothing meaningful to calculate a
  percentage against.
- New replicas HPA creates are picked up automatically by any existing
  Service pointing at that Deployment - the same label-selector mechanism
  from the Service section, no extra config needed there.
- Example: `checkout` set to autoscale between 2 and 10 replicas,
  targeting 50% average CPU. A traffic spike drives CPU usage up, HPA
  scales `checkout` from 3 replicas to 6 automatically; once traffic
  drops back down, it scales back down (with a cooldown period built in
  to avoid rapidly flapping up and down).

## Probes: Readiness, Liveness, and Startup

All three use the same underlying check mechanism (an HTTP GET, a TCP
socket connection, or running a command inside the container) - what
differs between them is what happens when the check fails. They're not
separate objects (no `kind:` of their own) - they're fields
(`readinessProbe`, `livenessProbe`, `startupProbe`) on a container's own
spec, inside a Pod.

### ▸ Readiness

Failing it pulls the Pod out of Service traffic until it passes again -
the container itself is left alone, untouched.

- A Pod's `Ready` condition means its containers have started *and*
  passed any configured readiness checks - not just "the process is
  running."
- Example: a `checkout` container that depends on a database connection
  can fail its readiness check while that connection is being
  (re-)established, so `kube-proxy` temporarily stops sending it traffic
  without killing it.

### ▸ Liveness

Failing it is far more drastic: kubelet **kills and restarts the
container**.

- For detecting a container that's technically still running but
  permanently stuck (e.g. deadlocked) - something Readiness alone
  wouldn't fix, since it only stops sending traffic rather than
  resolving the underlying problem.
- Example: an app whose main thread has deadlocked still has a running
  process, but can never recover on its own - a failing liveness check
  is what actually gets it restarted.

### ▸ Startup

Runs *before* the other two even begin checking, delaying them until a
slow-starting app has finished initializing.

- Prevents Liveness from prematurely killing a container that's simply
  still starting up (e.g. loading a large dataset on boot) rather than
  actually broken.
- Once the startup probe succeeds once, Liveness and Readiness take over
  checking as normal from that point on.

### ▸ `kubectl wait`

- `kubectl wait --for=condition=Ready ...` blocks until that's true (or
  times out) - more reliable than a fixed `sleep` guess.
- Combine with a `--field-selector` when waiting across many Pods at
  once, to exclude ones (like completed Jobs, above) that were never
  going to satisfy the condition in the first place.

## Custom Resource Definition (CRD)

How Kubernetes lets you add your own resource types to its API, beyond
the built-in ones covered above (Pod, Service, Deployment, ...).

- Installing a CRD teaches the API server about a brand-new `kind` -
  from then on, that custom type works exactly like a built-in one:
  `kubectl apply`/`get`/`watch` all just work on it.
- A CRD only defines the *shape* of the new resource (its schema) -
  something still has to actually act on instances of it. That's a
  **controller**: it watches objects of that custom kind and reconciles
  them, the same watch/compare/act loop as any built-in controller (see
  "The reconciliation loop" below).
- Example: `kind: Application` (ArgoCD) isn't a built-in Kubernetes
  resource - it's a CRD that ArgoCD installs, backed by ArgoCD's own
  controller watching it. The same is true of cert-manager's
  `Certificate` and MetalLB's `IPAddressPool`.

## Control Plane

The cluster's "brain" - a set of components that make global decisions
and keep the cluster's actual state matching what you've declared, as
distinct from Nodes (the "muscle" that actually runs Pods).

### ▸ API server

The single front door to the entire cluster - every `kubectl` command,
every other control plane component, everything goes through it.

- `kube-apiserver` is a REST API (JSON/YAML) that validates and stores
  every object covered in this doc (Pods, Services, Deployments, all of
  it). It has no business logic of its own (e.g. "keep 3 replicas
  running") - it just accepts, validates, stores, and serves objects for
  other components to read and watch.

### ▸ etcd

The cluster's actual database - a distributed, consistent key-value
store holding every object's current state.

- This is the real source of truth; the API server is just the front
  door to it. Nothing else - not the scheduler, not any controller -
  talks to etcd directly; everything goes through the API server.

### ▸ Scheduler

Decides *which Node* a newly-created Pod should run on.

- `kube-scheduler` factors in resource requests/limits, taints/
  tolerations, and affinity/anti-affinity - the exact concepts already
  covered above. It only makes the decision; the kubelet on the chosen
  Node is what actually starts the container.

### ▸ Controller manager

Runs the actual controllers behind ReplicaSet, Deployment, Job, and
everything else covered in "Types of Workloads."

- `kube-controller-manager` packages many separate control loops (one
  per object type) into a single process for efficiency - each one
  follows the same reconciliation pattern below.

### ▸ The reconciliation loop

The general pattern behind almost everything covered so far in this
document, not a separate mechanism per object type.

- Every controller follows the same basic loop: **watch** the current
  state (via the API server), **compare** it to the desired state (what
  you declared, e.g. `spec.replicas: 3`), and **act** to close any gap -
  repeated continuously, forever, not just once.
- This is the exact mechanism behind ReplicaSet ("count dropped below 3,
  create one"), Deployment (a rolling update as a sequence of these
  reconciliations), HPA ("current CPU vs. target CPU, adjust replicas"),
  and `kube-proxy` keeping its routing rules in sync with EndpointSlice.
- This is also why Kubernetes is described as **declarative**: you state
  the desired end result (`spec`), not the steps to get there - the
  reconciliation loop figures out, and continuously re-applies, whatever
  steps are needed, including recovering automatically from unexpected
  changes (someone manually deleting a Pod, a Node dying, etc.).
