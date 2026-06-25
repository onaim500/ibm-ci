# Architecture and Design

## Overview

This Ansible automation project implements a complete installation pipeline for the IBM Spyre Operator on OpenShift. It follows the manual installation steps documented in the IBM Spyre documentation but provides full automation and idempotency.

## Project Structure

```
ansible/
├── README.md                       # Main documentation
├── QUICKSTART.md                   # Quick start guide
├── ARCHITECTURE.md                 # This file - architecture overview
├── ansible.cfg                     # Ansible configuration
├── playbook.yml                    # Main orchestration playbook
├── requirements.txt                # Python dependencies
├── .gitignore                      # Git ignore rules
│
├── inventory/
│   ├── hosts.yml.example           # Simple inventory template
│   └── hosts.yml.example.complete  # Detailed inventory template
│
├── group_vars/
│   └── all.yml                     # Global variables and configuration
│
└── roles/
    ├── pci_passthrough/            # Role 1: PCI passthrough configuration
    │   └── tasks/
    │       └── main.yml
    │
    ├── kcli_setup/                 # Role 2: kcli installation
    │   └── tasks/
    │       └── main.yml
    │
    ├── openshift_cluster/          # Role 3: OpenShift deployment
    │   ├── tasks/
    │   │   └── main.yml
    │   └── templates/
    │       └── pci_device.xml.j2
    │
    ├── spyre_prerequisites/        # Role 4: Operator prerequisites
    │   └── tasks/
    │       └── main.yml
    │
    └── spyre_operator/             # Role 5: Spyre Operator installation
        └── tasks/
            └── main.yml
```

## Execution Flow

### Stage 1: PCI Passthrough Configuration (`pci_passthrough` role)

**Purpose:** Configure the host system to support PCI passthrough for IBM Spyre devices.

**Key Operations:**
1. Detect CPU vendor (Intel/AMD)
2. Update kernel parameters to enable IOMMU
3. Identify IBM Spyre Accelerator PCI IDs
4. Configure VFIO-PCI module
5. Reboot host if configuration changed
6. Verify IOMMU and VFIO are enabled

**Idempotency:** Only reboots if kernel parameters or module configuration changed.

**Prerequisites:** None

**Outputs:**
- `cpu_vendor` fact
- `spyre_pci_ids` fact (list of all detected Spyre devices)
- Configured `/etc/modprobe.d/vfio.conf`
- Configured `/etc/modules-load.d/vfio-pci.conf`

---

### Stage 2: kcli Setup (`kcli_setup` role)

**Purpose:** Install kcli and configure the virtualization environment.

**Key Operations:**
1. Install libvirt and KVM dependencies
2. Add user to qemu and libvirt groups
3. Enable and start libvirtd service
4. Install kcli tool
5. Create default storage pool (if needed)
6. Create default network (if needed)
7. Generate SSH key pair (if needed)

**Idempotency:** Skips already-installed components.

**Prerequisites:**
- Stage 1 complete

**Outputs:**
- kcli installed at `/usr/bin/kcli`
- Default storage pool at `/var/lib/libvirt/images`
- Default network configured
- SSH key at `/root/.ssh/id_rsa`

---

### Stage 3: OpenShift Cluster Deployment (`openshift_cluster` role)

**Purpose:** Deploy an OpenShift cluster and attach Spyre devices to worker nodes.

**Key Operations:**
1. Create OpenShift pull secret file
2. Deploy OpenShift cluster using kcli
3. Save cluster credentials
4. Copy oc CLI to /usr/local/bin
5. Verify cluster is accessible
6. Find Spyre PCI device address
7. Detach PCI device from host
8. Create PCI device XML
9. Attach PCI device to target worker VM
10. Reboot worker VM
11. Verify PCI device is visible in VM

**Idempotency:** Skips cluster creation if cluster already exists.

**Prerequisites:**
- Stage 2 complete
- OpenShift pull secret provided

**Outputs:**
- OpenShift cluster deployed
- `spyre_pci_address` fact
- `spyre_virsh_pci_id` fact
- Cluster credentials at `/root/ocp_credentials.txt`
- Kubeconfig at `/root/.kcli/clusters/<name>/auth/kubeconfig`
- oc CLI at `/usr/local/bin/oc`

**Critical Path:**
This is the longest-running stage (~45-60 minutes).

---

### Stage 4: Spyre Prerequisites (`spyre_prerequisites` role)

**Purpose:** Install and configure required operators and MachineConfigs.

**Key Operations:**
1. Install Node Feature Discovery (NFD) Operator
2. Create NFD instance
3. Verify NFD labeled the Spyre node with `pci-1014.present=true`
4. Install cert-manager Operator
5. Install Secondary Scheduler Operator
6. Label worker node with `node-role.kubernetes.io/spyre`
7. Apply MachineConfig for AIU kernel commandline
8. Apply MachineConfig for Spyre device plugin SELinux
9. Wait for MachineConfig to be applied (triggers node reboot)

**Idempotency:** OpenShift operators are idempotent; MachineConfigs only trigger reboot if changed.

**Prerequisites:**
- Stage 3 complete
- Kubeconfig available

**Outputs:**
- NFD, cert-manager, and Secondary Scheduler operators installed
- Node labeled with `spyre` role
- MachineConfigs applied
- Node configured with proper kernel parameters and SELinux policies

**Critical Path:**
MachineConfig application may trigger a node reboot (~5-10 minutes).

---

### Stage 5: Spyre Operator Installation (`spyre_operator` role)

**Purpose:** Install the IBM Spyre Operator and create SpyreClusterPolicy.

**Key Operations:**
1. Install IBM Spyre Operator from certified-operators catalog
2. Wait for operator to be ready
3. Create SpyreClusterPolicy with:
   - `externalDeviceReservation` enabled (for secondary scheduler)
   - `healthChecker` disabled
   - `podValidator` disabled
   - `cardManagement` disabled (for rev1 cards)
4. Wait for Spyre device plugin daemonset to be ready
5. Check SpyreNodeState for device health
6. Create post-installation instructions file

**Idempotency:** Operator and policy creation are idempotent.

**Prerequisites:**
- Stage 4 complete
- All prerequisite operators installed

**Outputs:**
- IBM Spyre Operator installed
- SpyreClusterPolicy created
- Spyre device plugin running
- SpyreNodeState showing device health
- Instructions file at `/root/spyre_installation_complete.txt`

---

## Data Flow

```
User Input (inventory + group_vars)
    ↓
[PCI Passthrough]
    ↓ (cpu_vendor, spyre_pci_ids)
[kcli Setup]
    ↓ (kcli, libvirt, ssh_key)
[OpenShift Cluster]
    ↓ (kubeconfig, spyre_pci_address, cluster credentials)
[Spyre Prerequisites]
    ↓ (NFD labels, cert-manager, MachineConfigs)
[Spyre Operator]
    ↓
Spyre-enabled OpenShift Cluster
```

## Key Variables

### Required Variables
- `ocp_pull_secret_content` or `ocp_pull_secret_file`: OpenShift pull secret

### Configurable Variables (with defaults)
- `ocp_cluster_name`: Cluster name (default: `ocp`)
- `ocp_domain`: Cluster domain (default: `example.com`)
- `ocp_worker_count`: Number of workers (default: `2`)
- `ocp_worker_memory`: Worker memory in MB (default: `32768`)
- `ocp_worker_cpus`: Worker CPUs (default: `12`)
- `spyre_target_worker`: Which worker to attach Spyre to (default: `0`)

### Computed Variables
- `cpu_vendor`: Detected from `lscpu`
- `spyre_pci_ids`: Detected from `lspci`
- `spyre_pci_address`: Detected from `lspci`
- `spyre_virsh_pci_id`: Computed from `spyre_pci_address`
- `kubeconfig_env`: Computed from `kubeconfig_path`

## Error Handling

### Host Reboot Handling
- PCI passthrough configuration may trigger host reboot
- MachineConfig application triggers worker node reboot
- Worker VM is rebooted after PCI device attachment
- All reboots include wait tasks to ensure system readiness

### Retry Logic
- Operator installation: 30-40 retries with 15-20s delay
- Node readiness: 60 retries with 10-20s delay
- NFD labeling: 10 retries with 15s delay
- SpyreNodeState health: 30 retries with 10s delay

### Failed Task Recovery
- Most tasks are idempotent and can be safely re-run
- Use tags to re-run specific stages after failures

## Security Considerations

### Secrets Management
- OpenShift pull secret can be provided inline or via file
- Pull secret is marked with `no_log: true`
- Credentials are saved with restricted permissions (0600)
- Consider using Ansible Vault for production deployments

### SSH Access
- Playbook requires root or sudo access
- SSH keys are preferred over passwords
- Host key checking can be disabled in ansible.cfg for initial runs

### SELinux
- SELinux policies are properly configured via MachineConfig
- Custom policy module for Spyre device plugin communication

## Limitations

### Current Implementation
- Attaches only the first detected Spyre device to worker-0
- Supports single-cluster deployments per host
- Configured for Spyre rev1 cards (cardManagement disabled)

### Extensibility Points
To support additional features:
1. Multiple Spyre devices: Loop over `spyre_pci_ids` in openshift_cluster role
2. Topology-aware allocation: Enable in SpyreClusterPolicy
3. Per-device allocation: Enable in SpyreClusterPolicy
4. DD2+ cards: Enable cardManagement in SpyreClusterPolicy

## Testing

### Smoke Tests (Manual)
```bash
# 1. Verify IOMMU
ansible ibm_hosts -i inventory/hosts.yml -m shell -a "dmesg | grep IOMMU"

# 2. Verify cluster
ansible ibm_hosts -i inventory/hosts.yml -m shell -a "export KUBECONFIG=/root/.kcli/clusters/ocp/auth/kubeconfig && oc get nodes"

# 3. Verify Spyre device
ansible ibm_hosts -i inventory/hosts.yml -m shell -a "export KUBECONFIG=/root/.kcli/clusters/ocp/auth/kubeconfig && oc describe spyrenodestate"
```

### Integration Testing
Run the full playbook against a test environment:
```bash
ansible-playbook -i inventory/hosts.yml playbook.yml --check --diff
ansible-playbook -i inventory/hosts.yml playbook.yml
```

## Performance

### Expected Runtimes
| Stage | Duration |
|-------|----------|
| PCI Passthrough | 5-10 min (with reboot) |
| kcli Setup | 5 min |
| OpenShift Cluster | 45-60 min |
| Spyre Prerequisites | 15-20 min (with node reboot) |
| Spyre Operator | 10-15 min |
| **Total** | **~90-120 min** |

### Optimization Opportunities
- Parallel operator installations (currently sequential for stability)
- Pre-downloaded container images
- Cached kcli installation script

## Troubleshooting Guide

See README.md and QUICKSTART.md for detailed troubleshooting steps.

Common issues:
1. **PCI device not found**: Verify hardware has IBM Spyre accelerator
2. **IOMMU not enabled**: Check BIOS settings for VT-d/AMD-Vi
3. **Cluster deployment timeout**: Check network connectivity and DNS
4. **Operator installation fails**: Verify pull secret is valid
5. **SpyreNodeState not healthy**: Check device plugin logs
