# IBM Spyre Operator Installation - Ansible Automation

This Ansible project automates the complete installation and configuration of the IBM Spyre Operator for OpenShift.

## Prerequisites

- Ansible 2.9 or higher installed on the control machine
- SSH access to the target IBM hardware host
- Root or sudo privileges on the target host
- OpenShift pull secret from Red Hat (https://console.redhat.com/openshift/install/pull-secret)

## Project Structure

```
ansible/
├── playbook.yml                    # Main playbook
├── inventory/
│   └── hosts.yml                   # Inventory file (template)
├── group_vars/
│   └── all.yml                     # Global variables
└── roles/
    ├── pci_passthrough/            # Configure PCI passthrough and IOMMU
    ├── kcli_setup/                 # Install and configure kcli
    ├── openshift_cluster/          # Deploy OpenShift cluster
    ├── spyre_prerequisites/        # Install NFD, cert-manager, etc.
    └── spyre_operator/             # Install and configure Spyre Operator
```

## Quick Start

1. **Update the inventory file** with your IBM hardware host FQDN:
   ```bash
   cp inventory/hosts.yml.example inventory/hosts.yml
   # Edit inventory/hosts.yml and replace 'ibm-hardware.example.com' with your actual FQDN
   ```

2. **Configure variables** in `group_vars/all.yml`:
   - Set your OpenShift pull secret path
   - Adjust cluster configuration (worker count, memory, CPUs, etc.)
   - Customize domain and network settings

3. **Run the playbook**:
   ```bash
   ansible-playbook -i inventory/hosts.yml playbook.yml
   ```

## Configuration

### Important Variables (group_vars/all.yml)

- `ocp_pull_secret_content`: Your OpenShift pull secret (JSON format)
- `ocp_cluster_name`: OpenShift cluster name (default: ocp)
- `ocp_domain`: Cluster domain (default: example.com)
- `ocp_worker_count`: Number of worker nodes (default: 2)
- `ocp_worker_memory`: Worker memory in MB (default: 32768)
- `ocp_worker_cpus`: Worker CPU count (default: 12)

### Running Specific Roles

You can run individual roles using tags:

```bash
# Only configure PCI passthrough
ansible-playbook -i inventory/hosts.yml playbook.yml --tags pci_passthrough

# Only install kcli
ansible-playbook -i inventory/hosts.yml playbook.yml --tags kcli_setup

# Only deploy OpenShift cluster
ansible-playbook -i inventory/hosts.yml playbook.yml --tags openshift_cluster

# Only install prerequisites
ansible-playbook -i inventory/hosts.yml playbook.yml --tags spyre_prerequisites

# Only install Spyre Operator
ansible-playbook -i inventory/hosts.yml playbook.yml --tags spyre_operator
```

## Post-Installation

After successful execution:

1. The OpenShift cluster will be accessible at: `https://console-openshift-console.apps.{{ ocp_cluster_name }}.{{ ocp_domain }}`
2. kubeadmin credentials will be saved in `/root/ocp_credentials.txt` on the target host
3. The kubeconfig will be at `/root/.kcli/clusters/{{ ocp_cluster_name }}/auth/kubeconfig`

## Notes

- The playbook will reboot the host after PCI passthrough configuration
- The playbook will wait for reboots and node readiness
- Multiple Spyre PCI devices will be detected and configured
- The first detected Spyre card will be attached to worker-0

## Troubleshooting

### Check IOMMU status
```bash
ansible ibm_hosts -i inventory/hosts.yml -m shell -a "dmesg | grep -E 'DMAR|IOMMU'"
```

### Verify Spyre device detection
```bash
ansible ibm_hosts -i inventory/hosts.yml -m shell -a "lspci -nn | grep -i 'IBM Spyre'"
```

### Check OpenShift cluster status
```bash
ansible ibm_hosts -i inventory/hosts.yml -m shell -a "export KUBECONFIG=/root/.kcli/clusters/ocp/auth/kubeconfig && oc get nodes"
```
