[← Back to roadmap index](README.md)

Updated todo list

**Plan (high level)**  
1. Provision VMs and network. 2. OS hardening & prerequisites. 3. Install container runtime & kube components. 4. Bootstrap control-plane(s) (HA if desired). 5. Join workers. 6. Install CNI, storage, ingress. 7. Install Argo CD and bootstrap apps. 8. Add monitoring, backups, and runbook.

**Choices & recommendation**  
- **Distribution**: Use plain `kubeadm` for production-like clusters and learning; use `k3s`/`microk8s` only for lightweight/simple setups.  
- **HA topology**: For true HA use 3 (or 5) control-plane nodes with an external/load‑balanced control-plane endpoint and an etcd cluster (external etcd or stacked etcd via kubeadm). Minimum recommended: 3 controllers + N workers.  
- **Load‑balancer for API**: Use an external LB (HAProxy/Nginx) or in-cluster virtual IP solutions (`kube-vip`, `keepalived`) for control-plane endpoint.  
- **CNI**: Prefer Calico or Cilium (network policies + observability); Flannel for simplest setup.  
- **Storage**: For PVs use Longhorn or Rook/Ceph for HA storage on VMs; `local-path` only for non-HA workloads.  
- **Ingress / Service LB**: Use MetalLB for `LoadBalancer` services in bare-metal/VMs, or use ingress with NodePort + external LB.

**VM & infra considerations**  
- **Networking**: Ensure bridged/host networking or routed networks so pods can reach each other across hosts. Allow required ports for control-plane, kubelet, etcd.  
- **Resources**: Controllers: 2-4 vCPU, 4-8GB RAM (min). Workers: depends on workloads. Disk: 40GB+ recommended.  
- **Time & DNS**: Sync time (NTP) and configure stable hostnames + DNS resolution for control-plane endpoint.  
- **Hyper-V specifics**: Prepare virtual switches and ensure Promiscuous mode / MAC passthrough if using some CNIs.

**Automation approach (recommended)**  
- **Provisioning**: Use Terraform/PowerShell/Hyper-V automation for VM creation.  
- **Configuration**: Use Ansible for idempotent OS prep, package installs, kernel params, disabling swap, CRI install, firewall rules, kubeadm config templating, and `kubeadm init/join`.  
- **Ansible structure**: inventory (group controllers/workers), roles: `prereqs`, `containerd/cri`, `kubeadm`, `kubelet`, `cni`, `storage`, `argocd`. Use `ansible-vault` for secrets (certs/tokens).  
- **CI/DR**: Keep manifests and cluster‑bootstrap playbooks in a git repo so ArgoCD can manage post‑bootstrap apps.

**HA details**  
- **Etcd**: Use odd-numbered cluster (3 or 5) for quorum. Prefer external etcd for complex clusters; stacked etcd (kubeadm) is simpler but still needs HA considerations.  
- **Control-plane endpoint**: Provide a single virtual IP or DNS that front-ends the API servers via LB. `kubeadm init` must use `controlPlaneEndpoint`.  
- **Certificates & backups**: Automate etcd snapshots and store them off-node. Plan certificate rotation and recovery steps.

**Argo CD setup notes**  
- **Install**: Deploy ArgoCD after cluster network and storage are healthy. Expose via ingress or `LoadBalancer` (MetalLB).  
- **Bootstrap model**: Use ArgoCD to manage namespace, ingress, monitoring, storage operators, and apps. Store ArgoCD admin secrets in a secure vault.  
- **Access & security**: Configure RBAC and SSO (OIDC/LDAP) for real teams; restrict cluster-admin tokens.

**Operational best practices**  
- **Observability**: Deploy metrics-server, Prometheus, Grafana, and a logging stack (EFK).  
- **Backups**: Regular etcd backups and periodic cluster-state snapshots. Test restores.  
- **Upgrade strategy**: Test upgrades in staging; follow kubeadm upgrade path; drain nodes before upgrading.  
- **Node lifecycle**: Scripts/playbooks for `cordon`, `drain`, `upgrade`, `rejoin`.  
- **Security**: Firewall rules, RBAC least privilege, network policies, image signing/scan.

**Validation checklist (after automation run)**  
- **Cluster state**: All control-plane and kube-system pods Running.  
- **Nodes**: `Ready` status for all nodes.  
- **Pod networking**: Pods on different nodes can reach each other.  
- **Service LB**: `LoadBalancer` services get IPs (MetalLB).  
- **Storage**: PVCs bind and pods can write persistent data.  
- **ArgoCD**: ArgoCD UI reachable, can sync a demo app.

**Next steps I can help with**  
- Draft a concrete Ansible playbook/role layout and YAML templates.  
- Produce a step-by-step kubeadm HA checklist (commands & config snippets).  
- Create Terraform/PowerShell examples for Hyper‑V VM provisioning.

Which next step do you want me to prepare first?