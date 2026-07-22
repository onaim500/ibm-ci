# IBM Spyre Operator - Automated Installation

This repository contains complete automation for installing the IBM Spyre Operator on OpenShift using Ansible.

## 📁 Repository Structure

```
ibm-ci/
├── ANSIBLE_PROJECT_SUMMARY.md      # Detailed project summary and overview
└── ansible/                        # Complete Ansible automation project
    ├── README.md                   # Ansible project documentation
    ├── QUICKSTART.md               # Quick start guide
    ├── ARCHITECTURE.md             # Architecture and design details
    ├── Makefile                    # Convenience commands
    ├── playbook.yml                # Main playbook
    ├── ansible.cfg                 # Ansible configuration
    ├── inventory/                  # Inventory templates
    ├── group_vars/                 # Configuration variables
    └── roles/                      # 5 automation roles
        ├── pci_passthrough/        # Stage 1: PCI & IOMMU config
        ├── kcli_setup/             # Stage 2: kcli installation
        ├── openshift_cluster/      # Stage 3: OpenShift deployment
        ├── spyre_prerequisites/    # Stage 4: Operator prerequisites
        └── spyre_operator/         # Stage 5: Spyre operator
```

## 🚀 Quick Start

```bash
# 1. Navigate to the Ansible project
cd ansible

# 2. Create inventory file
cp inventory/hosts.yml.example inventory/hosts.yml
vim inventory/hosts.yml  # Set your IBM hardware FQDN

# 3. Configure OpenShift pull secret
vim group_vars/all.yml   # Add your pull secret

# 4. Run the installation
make install
```

## 📖 Documentation

- **[ANSIBLE_PROJECT_SUMMARY.md](./ANSIBLE_PROJECT_SUMMARY.md)** - Start here for complete overview
- **[ansible/QUICKSTART.md](./ansible/QUICKSTART.md)** - Fast-track installation guide
- **[ansible/README.md](./ansible/README.md)** - Detailed Ansible project documentation
- **[ansible/ARCHITECTURE.md](./ansible/ARCHITECTURE.md)** - Architecture and design details

## ✨ What This Automates

This Ansible project automates the **complete end-to-end installation** of the IBM Spyre Operator:

1. **PCI Passthrough Configuration** - Enable IOMMU, configure VFIO
2. **kcli Setup** - Install virtualization tools and dependencies
3. **OpenShift Cluster** - Deploy cluster and attach Spyre devices
4. **Prerequisites** - NFD, cert-manager, Secondary Scheduler operators
5. **Spyre Operator** - IBM Spyre Operator installation and configuration

**Estimated Runtime:** 90-120 minutes (fully automated)

## 🎯 Key Features

- ✅ **Fully Automated** - From bare metal to production Spyre cluster
- ✅ **Idempotent** - Safe to run multiple times
- ✅ **Configurable** - Customize cluster size, resources, and settings
- ✅ **Well Documented** - Comprehensive docs and inline comments
- ✅ **Production Ready** - Error handling, retries, verification
- ✅ **Stage-based Execution** - Run individual stages with tags

## 📋 Prerequisites

- Ansible 2.9+ on control machine
- SSH access to IBM hardware host (root or sudo)
- OpenShift pull secret from Red Hat Console
- IBM Spyre Accelerator hardware installed

## 🔧 Configuration

Key variables in `ansible/group_vars/all.yml`:

| Variable | Description | Default |
|----------|-------------|---------|
| `ocp_pull_secret_content` | OpenShift pull secret (required) | - |
| `ocp_cluster_name` | Cluster name | `ocp` |
| `ocp_domain` | Cluster domain | `example.com` |
| `ocp_worker_count` | Number of workers | `2` |
| `ocp_worker_memory` | Worker memory (MB) | `32768` |
| `ocp_worker_cpus` | Worker CPUs | `12` |

See documentation for full configuration options.

## 🏃 Running Individual Stages

```bash
cd ansible

# Run specific stages using make targets
make stage1    # PCI passthrough only
make stage2    # kcli setup only
make stage3    # OpenShift cluster only
make stage4    # Prerequisites only
make stage5    # Spyre operator only

# Or use Ansible tags
ansible-playbook -i inventory/hosts.yml playbook.yml --tags pci_passthrough
ansible-playbook -i inventory/hosts.yml playbook.yml --tags openshift_cluster
```

## 📊 Installation Stages

| Stage | Duration | Description |
|-------|----------|-------------|
| 1. PCI Passthrough | 5-10 min | Configure IOMMU and VFIO |
| 2. kcli Setup | 5 min | Install virtualization tools |
| 3. OpenShift Cluster | 45-60 min | Deploy cluster via kcli |
| 4. Spyre Prerequisites | 15-20 min | Install required operators |
| 5. Spyre Operator | 10-15 min | Install Spyre operator |

## 🔍 Post-Installation

After successful installation:

**Access OpenShift Console:**
```
https://console-openshift-console.apps.ocp.example.com
```

**Get Credentials:**
```bash
ssh root@your-ibm-host
cat /root/ocp_credentials.txt
```

**Verify Spyre Installation:**
```bash
export KUBECONFIG=/root/.kcli/clusters/ocp/auth/kubeconfig
oc get nodes
oc describe spyrenodestate
```

## 🆘 Troubleshooting

**Check connectivity:**
```bash
cd ansible
make verify
```

**Run in check mode (dry run):**
```bash
make check
```

**View verbose output:**
```bash
ansible-playbook -i inventory/hosts.yml playbook.yml -vvv
```

See [ansible/README.md](./ansible/README.md) for comprehensive troubleshooting guide.

## 🔐 Security

- Use Ansible Vault for sensitive data (pull secrets, passwords)
- SSH key-based authentication recommended
- All credentials saved with restricted permissions (0600)
- No secrets logged to console (`no_log: true`)

## Prow CI Integration

This repository is onboarded to [OpenShift CI (Prow)](https://docs.ci.openshift.org/) for automated testing. The CI configuration lives in [openshift/release](https://github.com/openshift/release).

### How It Works

```
PR opened on rh-ecosystem-edge/ibm-ci
        │
        ▼
   Prow triggers ci-operator
        │
        ├─► "images" job (auto, every PR)
        │     Builds Containerfile → verifies image builds cleanly
        │
        └─► "deploy-spyre-operator" job (manual: /test deploy-spyre-operator)
              │
              ▼
        ci-operator builds the "ibm-ci" image from Containerfile
        (UBI9 + ansible + make + all repo files via COPY . .)
              │
              ▼
        Creates a pod using the built image with:
          - Vault secrets mounted at /var/run/ibm-ci/
          - IBM_HOST env var set to target hardware
              │
              ▼
        Deploy script (ibm-ci-deploy-commands.sh) runs:
          1. Decodes SSH private key from Vault
          2. Copies pull secret from Vault
          3. Sets ocp_pull_secret_file in group_vars/all.yml
          4. Generates Ansible inventory with target host
          5. Runs: make -C ansible install
              │
              ▼
        Ansible connects via SSH to IBM Spyre hardware
        and runs all 5 deployment stages (~90-120 min)
```

### CI Files in openshift/release

| Path | Purpose |
|------|---------|
| `ci-operator/config/rh-ecosystem-edge/ibm-ci/` | CI operator config (image build + test definitions) |
| `ci-operator/step-registry/ibm-ci/deploy/` | Step-registry ref: deploy script, metadata, credentials |
| `ci-operator/jobs/rh-ecosystem-edge/ibm-ci/` | Generated Prow jobs (auto-generated, never edit manually) |
| `core-services/prow/02_config/rh-ecosystem-edge/ibm-ci/` | Prow plugins and Tide merge automation |

### Credentials (Vault)

Secrets are stored in [DPTP Vault](https://vault.ci.openshift.org) and auto-synced to the CI cluster:

| Vault Key | Mounted At | Used For |
|-----------|-----------|----------|
| `private-key` | `/var/run/ibm-ci/private-key` | Base64-encoded SSH key for target host |
| `pull-secret` | `/var/run/ibm-ci/pull-secret` | Red Hat pull secret JSON for image registry |

Managed via secret collection at [selfservice.vault.ci.openshift.org](https://selfservice.vault.ci.openshift.org). Synced to Kubernetes secret `ibm-ci` in namespace `test-credentials`.

### Triggering CI Jobs

On any PR to this repo:
- **`/test images`** — runs automatically, builds the Containerfile
- **`/test deploy-spyre-operator`** — manual trigger, runs full Ansible deployment on IBM hardware

### The Containerfile

The `Containerfile` serves dual purpose:
1. **Defines the CI execution environment** — installs ansible, make, openssh
2. **Bundles the repo** — `COPY . .` includes all ansible playbooks and roles in the image

This is required because Prow step-registry pods do not auto-mount source code. The image must contain everything needed to run the deployment.

## 📝 License

This automation project is provided as-is for IBM Spyre Operator installation.

## 🤝 Contributing

For issues or improvements:
1. Review existing documentation
2. Test changes in a development environment
3. Update documentation for any new features

## 📚 Additional Resources

- [IBM Spyre Documentation](https://www.ibm.com/docs/spyre-operator)
- [OpenShift Documentation](https://docs.openshift.com/)
- [Ansible Documentation](https://docs.ansible.com/)
- [kcli Documentation](https://kcli.readthedocs.io/)
