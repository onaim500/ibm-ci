# Quick Start Guide

## Prerequisites

1. Install Ansible on your control machine:
   ```bash
   pip install ansible
   # or
   dnf install ansible
   # or
   apt install ansible
   ```

2. Get your OpenShift pull secret from:
   https://console.redhat.com/openshift/install/pull-secret

## Setup

1. **Create inventory file from template:**
   ```bash
   cd ansible
   cp inventory/hosts.yml.example inventory/hosts.yml
   ```

2. **Edit inventory file** and replace `ibm-hardware.example.com` with your actual IBM hardware FQDN:
   ```bash
   vim inventory/hosts.yml
   ```

3. **Configure your OpenShift pull secret** in `group_vars/all.yml`:
   ```bash
   vim group_vars/all.yml
   ```
   
   Set the `ocp_pull_secret_content` variable with your pull secret JSON, or provide a path via `ocp_pull_secret_file`.

4. **Review and customize other variables** in `group_vars/all.yml`:
   - Cluster name and domain
   - Worker count, memory, and CPU allocations
   - Network configuration

## Run the Playbook

**Full installation:**
```bash
ansible-playbook -i inventory/hosts.yml playbook.yml
```

**Dry run (check mode):**
```bash
ansible-playbook -i inventory/hosts.yml playbook.yml --check
```

**Run with verbose output:**
```bash
ansible-playbook -i inventory/hosts.yml playbook.yml -vvv
```

## Run Individual Stages

You can run specific parts of the installation using tags:

```bash
# Stage 1: Configure PCI passthrough
ansible-playbook -i inventory/hosts.yml playbook.yml --tags pci_passthrough

# Stage 2: Install kcli
ansible-playbook -i inventory/hosts.yml playbook.yml --tags kcli_setup

# Stage 3: Deploy OpenShift cluster
ansible-playbook -i inventory/hosts.yml playbook.yml --tags openshift_cluster

# Stage 4: Install prerequisites (NFD, cert-manager, etc.)
ansible-playbook -i inventory/hosts.yml playbook.yml --tags spyre_prerequisites

# Stage 5: Install Spyre Operator
ansible-playbook -i inventory/hosts.yml playbook.yml --tags spyre_operator
```

## Expected Runtime

- **PCI Passthrough**: ~5-10 minutes (includes host reboot)
- **kcli Setup**: ~5 minutes
- **OpenShift Cluster**: ~45-60 minutes
- **Spyre Prerequisites**: ~15-20 minutes (includes MachineConfig node reboot)
- **Spyre Operator**: ~10-15 minutes

**Total**: ~90-120 minutes

## After Installation

1. **Access OpenShift Console:**
   ```
   https://console-openshift-console.apps.ocp.example.com
   ```
   (Replace with your actual cluster name and domain)

2. **Get kubeadmin credentials:**
   ```bash
   ssh root@ibm-hardware.example.com
   cat /root/ocp_credentials.txt
   ```

3. **Use oc CLI from the target host:**
   ```bash
   ssh root@ibm-hardware.example.com
   export KUBECONFIG=/root/.kcli/clusters/ocp/auth/kubeconfig
   oc get nodes
   oc describe spyrenodestate
   ```

## Troubleshooting

### Check connectivity to target host
```bash
ansible ibm_hosts -i inventory/hosts.yml -m ping
```

### View detailed facts from target host
```bash
ansible ibm_hosts -i inventory/hosts.yml -m setup
```

### Check if Spyre devices are detected
```bash
ansible ibm_hosts -i inventory/hosts.yml -m shell -a "lspci -nn | grep -i 'IBM Spyre'"
```

### Verify IOMMU is enabled
```bash
ansible ibm_hosts -i inventory/hosts.yml -m shell -a "dmesg | grep -E 'DMAR|IOMMU'"
```

### Check OpenShift cluster status
```bash
ansible ibm_hosts -i inventory/hosts.yml -m shell -a "export KUBECONFIG=/root/.kcli/clusters/ocp/auth/kubeconfig && oc get nodes"
```

### Re-run failed tasks
If a task fails, fix the issue and re-run the playbook. Ansible is idempotent, so it will skip already-completed tasks.

## Advanced Usage

### Use a different user (non-root)
Edit `inventory/hosts.yml`:
```yaml
ibm_hosts:
  hosts:
    ibm-hardware.example.com:
      ansible_user: youruser
      ansible_become: yes
      ansible_become_password: "{{ vault_ansible_become_password }}"
```

### Use Ansible Vault for secrets
```bash
# Create vault file for pull secret
ansible-vault create group_vars/vault.yml

# Add to vault.yml:
vault_ocp_pull_secret: '{"auths": ... }'

# Reference in all.yml:
ocp_pull_secret_content: "{{ vault_ocp_pull_secret }}"

# Run playbook with vault
ansible-playbook -i inventory/hosts.yml playbook.yml --ask-vault-pass
```

### Custom SSH configuration
Edit `ansible.cfg` or `inventory/hosts.yml`:
```yaml
ansible_ssh_common_args: '-o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null'
ansible_port: 2222
```
