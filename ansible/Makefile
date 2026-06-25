.PHONY: help setup install check verify clean stage1 stage2 stage3 stage4 stage5

INVENTORY ?= inventory/hosts.yml
PLAYBOOK ?= playbook.yml

help:
	@echo "IBM Spyre Operator - Ansible Automation"
	@echo "========================================"
	@echo ""
	@echo "Available targets:"
	@echo "  make setup        - Setup inventory and configuration files"
	@echo "  make install      - Run full installation"
	@echo "  make check        - Dry run (check mode)"
	@echo "  make verify       - Verify connectivity to target host"
	@echo ""
	@echo "Run individual stages:"
	@echo "  make stage1       - PCI passthrough configuration"
	@echo "  make stage2       - kcli setup"
	@echo "  make stage3       - OpenShift cluster deployment"
	@echo "  make stage4       - Spyre prerequisites"
	@echo "  make stage5       - Spyre operator installation"
	@echo ""
	@echo "Advanced:"
	@echo "  make install INVENTORY=inventory/prod.yml"
	@echo "  make install VERBOSE=-vvv"
	@echo "  make clean        - Clean up generated files"

setup:
	@if [ ! -f $(INVENTORY) ]; then \
		cp inventory/hosts.yml.example $(INVENTORY); \
		echo "Created $(INVENTORY) from template"; \
		echo "Please edit $(INVENTORY) and set your IBM hardware FQDN"; \
	else \
		echo "$(INVENTORY) already exists"; \
	fi

install: setup
	ansible-playbook -i $(INVENTORY) $(PLAYBOOK) $(VERBOSE)

check: setup
	ansible-playbook -i $(INVENTORY) $(PLAYBOOK) --check --diff

verify:
	ansible ibm_hosts -i $(INVENTORY) -m ping

stage1: setup
	ansible-playbook -i $(INVENTORY) $(PLAYBOOK) --tags pci_passthrough $(VERBOSE)

stage2: setup
	ansible-playbook -i $(INVENTORY) $(PLAYBOOK) --tags kcli_setup $(VERBOSE)

stage3: setup
	ansible-playbook -i $(INVENTORY) $(PLAYBOOK) --tags openshift_cluster $(VERBOSE)

stage4: setup
	ansible-playbook -i $(INVENTORY) $(PLAYBOOK) --tags spyre_prerequisites $(VERBOSE)

stage5: setup
	ansible-playbook -i $(INVENTORY) $(PLAYBOOK) --tags spyre_operator $(VERBOSE)

clean:
	rm -f *.retry *.log
	@echo "Cleaned up retry and log files"
