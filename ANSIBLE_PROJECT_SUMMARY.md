# IBM Spyre Operator - Ansible Automation Project

## Overview

This project provides complete automation for installing the IBM Spyre Operator on OpenShift using Ansible. It implements all the manual steps from the IBM Spyre documentation as idempotent, reusable Ansible playbooks and roles.

## What's Been Created

A complete Ansible project with the following structure:

```
ansible/
├── Documentation
│   ├── README.md              # Main documentation and overview
│   ├── QUICKSTART.md          # Quick start guide for users
│   ├── ARCHITECTURE.md        # Detailed architecture and design
│   └── requirements.txt       # Python dependencies
│
├── Configuration
│   ├── ansible.cfg            # Ansible runtime configuration
│   ├── .gitignore             # Git ignore rules
│   └── group_vars/all.yml     # Global variables and settings
│
├── Inventory
│   ├── hosts.yml.example           # Simple inventory template
│   └── hosts.yml.example.complete  # Detailed inventory with options
│
├── Playbook
│   └── playbook.yml           # Main orchestration playbook
│
└── Roles (5 roles implementing the complete workflow)
    ├── 1. pci_passthrough/        # Configure PCI passthrough and IOMMU
    ├── 2. kcli_setup/             # Install kcli and dependencies
    ├── 3. openshift_cluster/      # Deploy OpenShift and attach Spyre
    ├── 4. spyre_prerequisites/    # Install NFD, cert-manager, etc.
    └── 5. spyre_operator/         # Install IBM Spyre Operator
```

## Key Features

### ✅ Complete Automation
- All manual steps from IBM Spyre.md are fully automated
- From bare metal to running Spyre Operator in one command
- Estimated runtime: 90-120 minutes

### ✅ Idempotent & Safe
- Can be run multiple times without issues
- Skips already-completed steps
- Only reboots when configuration changes
- Comprehensive verification at each stage

### ✅ Configurable
- Customizable cluster size (workers, memory, CPUs)
- Flexible network and domain configuration
- Support for multiple Spyre devices
- Environment-specific variable overrides

### ✅ Well-Documented
- Three comprehensive documentation files
- Inline comments explaining complex operations
- Troubleshooting guides
- Architecture documentation

### ✅ Production-Ready
- Proper error handling and retries
- Secure secrets management (with Ansible Vault support)
- Logging and output saved to files
- Post-installation verification

## Quick Start

### 1. Setup Inventory
```bash
cd ansible
cp inventory/hosts.yml.example inventory/hosts.yml
vim inventory/hosts.yml  # Replace ibm-hardware.example.com with your FQDN
```

### 2. Configure Variables
```bash
vim group_vars/all.yml  # Add your OpenShift pull secret
```

### 3. Run the Playbook
```bash
ansible-playbook -i inventory/hosts.yml playbook.yml
```

## What Gets Installed

The playbook executes these stages in order:

### Stage 1: PCI Passthrough (5-10 min)
- Detects CPU vendor (Intel/AMD)
- Enables IOMMU in kernel parameters
- Identifies IBM Spyre Accelerator devices
- Configures VFIO-PCI module
- Reboots host (if needed)
- Verifies IOMMU and VFIO are active

### Stage 2: kcli Setup (5 min)
- Installs libvirt, KVM, and dependencies
- Installs kcli tool
- Creates default storage pool and network
- Generates SSH key pair

### Stage 3: OpenShift Cluster (45-60 min)
- Deploys OpenShift cluster via kcli
  - 3 control plane nodes
  - 2 worker nodes (configurable)
  - Configurable memory and CPU
- Attaches Spyre PCI device to worker-0
- Reboots worker VM
- Verifies PCI device is visible in VM
- Saves cluster credentials

### Stage 4: Spyre Prerequisites (15-20 min)
- Installs Node Feature Discovery (NFD) Operator
- Installs cert-manager Operator
- Installs Secondary Scheduler Operator
- Labels worker node with `spyre` role
- Applies MachineConfigs for:
  - Kernel parameters (VFIO, IOMMU)
  - SELinux policies
  - Device plugin directories
- Waits for MachineConfig node reboot

### Stage 5: Spyre Operator (10-15 min)
- Installs IBM Spyre Operator
- Creates SpyreClusterPolicy with:
  - External device reservation enabled
  - Health checker disabled
  - Pod validator disabled
  - Card management disabled (for rev1 cards)
- Waits for device plugin daemonset
- Verifies SpyreNodeState health
- Creates post-installation instructions

## Running Individual Stages

You can run specific stages using tags:

```bash
# Run only PCI passthrough configuration
ansible-playbook -i inventory/hosts.yml playbook.yml --tags pci_passthrough

# Run only OpenShift cluster deployment
ansible-playbook -i inventory/hosts.yml playbook.yml --tags openshift_cluster

# Run only Spyre operator installation
ansible-playbook -i inventory/hosts.yml playbook.yml --tags spyre_operator
```

Available tags:
- `pci_passthrough` or `pci`
- `kcli_setup` or `kcli`
- `openshift_cluster`, `openshift`, or `ocp`
- `spyre_prerequisites` or `prerequisites`
- `spyre_operator` or `spyre`

## Configuration Options

Key variables in `group_vars/all.yml`:

| Variable | Default | Description |
|----------|---------|-------------|
| `ocp_pull_secret_content` | (required) | OpenShift pull secret JSON |
| `ocp_cluster_name` | `ocp` | Cluster name |
| `ocp_domain` | `example.com` | Cluster domain |
| `ocp_worker_count` | `2` | Number of worker nodes |
| `ocp_worker_memory` | `32768` | Worker memory (MB) |
| `ocp_worker_cpus` | `12` | Worker CPU count |
| `ocp_ctlplane_count` | `3` | Control plane count |
| `spyre_target_worker` | `0` | Which worker gets Spyre device |

## After Installation

### Access the Cluster

1. **OpenShift Console:**
   ```
   https://console-openshift-console.apps.ocp.example.com
   ```

2. **Get Credentials:**
   ```bash
   ssh root@your-ibm-hardware.example.com
   cat /root/ocp_credentials.txt
   ```

3. **Use oc CLI:**
   ```bash
   ssh root@your-ibm-hardware.example.com
   export KUBECONFIG=/root/.kcli/clusters/ocp/auth/kubeconfig
   oc get nodes
   ```

### Verify Installation

```bash
# Check SpyreNodeState
oc describe spyrenodestate ocp-worker-0.example.com

# Verify device health
oc get spyrenodestate -o wide

# Check Spyre operator pods
oc get pods -n ibm-spyre-operator
```

## Files Created on Target Host

| File | Purpose |
|------|---------|
| `/root/ocp_credentials.txt` | Cluster credentials and access info |
| `/root/ocp_cluster_install.log` | Full kcli installation output |
| `/root/spyre_pci_device.xml` | PCI device XML for virsh |
| `/root/spyre_installation_complete.txt` | Post-installation instructions |
| `/root/.kcli/clusters/ocp/` | Cluster data and kubeconfig |

## Troubleshooting

### Common Issues

**Issue:** PCI device not found
```bash
ansible ibm_hosts -i inventory/hosts.yml -m shell -a "lspci -nn | grep -i IBM"
```
**Solution:** Verify IBM Spyre hardware is installed

**Issue:** IOMMU not enabled
```bash
ansible ibm_hosts -i inventory/hosts.yml -m shell -a "dmesg | grep IOMMU"
```
**Solution:** Enable VT-d (Intel) or AMD-Vi (AMD) in BIOS

**Issue:** Cluster deployment timeout
**Solution:** Check network connectivity and DNS resolution

**Issue:** Operator installation fails
**Solution:** Verify OpenShift pull secret is valid

**Issue:** SpyreNodeState not healthy
```bash
oc logs -n ibm-spyre-operator -l app=spyre-device-plugin
```
**Solution:** Check device plugin logs for errors

### Re-running Failed Tasks

The playbook is idempotent. If a stage fails, fix the issue and re-run:

```bash
# Re-run entire playbook (skips completed steps)
ansible-playbook -i inventory/hosts.yml playbook.yml

# Re-run only failed stage
ansible-playbook -i inventory/hosts.yml playbook.yml --tags <stage-tag>
```

## Advanced Usage

### Use Ansible Vault for Secrets

```bash
# Create vault file
ansible-vault create group_vars/vault.yml

# Add your pull secret to vault.yml:
vault_ocp_pull_secret: '{"auths": {...}}'

# Update group_vars/all.yml:
ocp_pull_secret_content: "{{ vault_ocp_pull_secret }}"

# Run with vault password
ansible-playbook -i inventory/hosts.yml playbook.yml --ask-vault-pass
```

### Multiple Environments

Create separate inventory files:

```bash
inventory/
├── dev.yml      # Development environment
├── staging.yml  # Staging environment
└── prod.yml     # Production environment

# Run against specific environment
ansible-playbook -i inventory/prod.yml playbook.yml
```

### Custom SSH Configuration

Edit `inventory/hosts.yml`:

```yaml
ibm_hosts:
  hosts:
    ibm-hardware.example.com:
      ansible_user: myuser
      ansible_become: yes
      ansible_ssh_private_key_file: ~/.ssh/custom_key
      ansible_port: 2222
```

## Documentation

- **README.md**: Complete overview and usage guide
- **QUICKSTART.md**: Fast-track guide for getting started
- **ARCHITECTURE.md**: Detailed architecture and design decisions

## Testing

### Dry Run
```bash
ansible-playbook -i inventory/hosts.yml playbook.yml --check
```

### Verbose Output
```bash
ansible-playbook -i inventory/hosts.yml playbook.yml -vvv
```

### Verify Connectivity
```bash
ansible ibm_hosts -i inventory/hosts.yml -m ping
```

## Support and Extension

### Adding Support for Multiple Spyre Devices

Edit `roles/openshift_cluster/tasks/main.yml` to loop over all detected devices instead of just using the first one.

### Enabling Advanced Features

Edit the SpyreClusterPolicy in `roles/spyre_operator/tasks/main.yml`:

```yaml
spec:
  experimentalMode:
    externalDeviceReservation:
      enabled: true
    topologyAwareAllocation:      # Add for tier-based allocation
      enabled: true
    perDeviceAllocation:          # Add for direct PCI selection
      enabled: true
  cardManagement:                 # Enable for DD2+ cards
    enabled: true
  healthChecker:                  # Enable health checking
    enabled: true
  podValidator:                   # Enable pod validation
    enabled: true
```

## Project Metadata

- **Created:** Based on IBM Spyre.md documentation
- **Ansible Version Required:** 2.9+
- **Target OS:** RHEL 8+, CentOS 8+, Rocky Linux 8+
- **OpenShift Version:** 4.20.9 (configurable)
- **Tested:** Designed for IBM Spyre rev1 cards

## Next Steps

1. Copy this project to your Ansible control machine
2. Review and customize `group_vars/all.yml`
3. Create your inventory file from the template
4. Add your OpenShift pull secret
5. Run the playbook!

For questions or issues, refer to:
- README.md for detailed documentation
- QUICKSTART.md for quick reference
- ARCHITECTURE.md for technical deep dive
