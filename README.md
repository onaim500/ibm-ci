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

This repository is onboarded to [OpenShift CI (Prow)](https://docs.ci.openshift.org/) for automated testing.

Two repos work together:
- **[openshift/release](https://github.com/openshift/release)** — the CI configuration that tells Prow what to build, when to trigger, how to test, and which credentials to use. Everything runs from here.
- **This repo** (`rh-ecosystem-edge/ibm-ci`) — the source code that gets cloned and built by ci-operator. It provides the `Containerfile` and the Ansible playbooks.

### CI Workflow

```
openshift/release (CI config repo — where everything runs from)
│
├── ci-operator/jobs/.../rh-ecosystem-edge-ibm-ci-main-presubmits.yaml  [auto-generated]
│   Prow reads this to know WHEN to trigger (PR events, /test commands)
│       │
│       ▼
│   PR opened or "/test deploy-spyre-operator" on rh-ecosystem-edge/ibm-ci
│       │
│       ▼
├── ci-operator/config/.../rh-ecosystem-edge-ibm-ci-main.yaml  [source of truth]
│   ci-operator reads this to know WHAT to do:
│   │
│   │   zz_generated_metadata:
│   │     org: rh-ecosystem-edge        ──► tells ci-operator to clone
│   │     repo: ibm-ci                      rh-ecosystem-edge/ibm-ci
│   │     branch: main                      at the PR's commit
│   │
│   │   images:
│   │     dockerfile_path: Containerfile
│   │     to: ibm-ci                    ──► build image from Containerfile
│   │                                       using cloned repo as build context
│   │                                       tag it "ibm-ci" internally
│   │
│   │   tests:
│   │     as: deploy-spyre-operator     ──► job name (/test deploy-spyre-operator)
│   │     ref: ibm-ci-deploy            ──► look up step-registry ref below
│   │
│   ▼
├── ci-operator/step-registry/ibm-ci/deploy/  [defines HOW the test runs]
│   │
│   ├── ibm-ci-deploy-ref.yaml
│   │     as: ibm-ci-deploy             ──► matches "ref: ibm-ci-deploy" above
│   │     from: ibm-ci                  ──► run in the image built above
│   │     credentials:                      (same name as "to: ibm-ci")
│   │       name: ibm-ci               ──► mount Vault secret at /var/run/ibm-ci/
│   │       namespace: test-credentials
│   │     env: IBM_HOST                 ──► target hardware hostname
│   │     commands: ibm-ci-deploy-commands.sh
│   │
│   └── ibm-ci-deploy-commands.sh       ──► the actual deploy script
│         Runs inside a pod using the built "ibm-ci" image:
│         1. Decode SSH key from Vault (/var/run/ibm-ci/private-key)
│         2. Copy pull secret from Vault (/var/run/ibm-ci/pull-secret)
│         3. Set ocp_pull_secret_file in group_vars/all.yml
│         4. Generate ansible/inventory/hosts.yml with target host
│         5. Run: make -C ansible install
│              │
│              │ SSH connection
│              ▼
│         IBM Spyre Hardware (nvd-srv-38.nvidia.eng.rdu2.dc.redhat.com)
│         Ansible runs 5 stages (~90-120 min):
│           1. PCI passthrough    (5-10 min)
│           2. kcli setup         (5 min)
│           3. OpenShift cluster  (45-60 min)
│           4. Prerequisites      (15-20 min)
│           5. Spyre operator     (10-15 min)
│
└── core-services/prow/02_config/.../   [Prow plugins + merge automation]
    ├── _pluginconfig.yaml              ──► enables lgtm, approve, trigger, etc.
    └── _prowconfig.yaml                ──► Tide merge rules for this repo
```

### CI Jobs

| Job | Trigger | What it does |
|-----|---------|-------------|
| `images` | Automatic on every PR | Builds the Containerfile only — a quick sanity check that the image compiles. Does NOT deploy anything. |
| `deploy-spyre-operator` | Manual: `/test deploy-spyre-operator` | Builds the image first (same as `images`), THEN creates a test pod and runs the full Ansible deployment on IBM hardware. |

Both jobs build the image. The `images` job is a fast check on every PR.
The `deploy-spyre-operator` job builds the same image and then uses it to run the deployment.

### The Containerfile

```dockerfile
FROM registry.access.redhat.com/ubi9/ubi:latest
RUN dnf install -y python3 python3-pip openssh-clients make && \
    pip3 install ansible>=2.9 jinja2>=2.11 && \
    dnf clean all
WORKDIR /ibm-ci
COPY . .
```

The Containerfile does two things:
1. **Installs CI tools** — ansible, make, openssh-clients (needed to SSH to the target)
2. **Bundles the repo** — `COPY . .` includes all Ansible playbooks and roles in the image

`COPY . .` is required because step-registry test pods do not auto-mount source code.
The built image must contain everything the deploy script needs.

### Credentials (Vault)

Secrets are stored in [DPTP Vault](https://vault.ci.openshift.org) and auto-synced to the CI cluster. No credentials are stored in git.

| Vault Key | Mounted At in Pod | Used For |
|-----------|-------------------|----------|
| `private-key` | `/var/run/ibm-ci/private-key` | Base64-encoded SSH key for target host |
| `pull-secret` | `/var/run/ibm-ci/pull-secret` | Red Hat pull secret JSON for image registry |

The Vault secret collection is managed at [selfservice.vault.ci.openshift.org](https://selfservice.vault.ci.openshift.org).
The sync system mirrors it to a Kubernetes secret named `ibm-ci` in the `test-credentials`
namespace on CI clusters. The step-registry ref mounts this secret into the test pod.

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
