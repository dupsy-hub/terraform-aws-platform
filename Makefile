SHELL := /bin/bash
.DEFAULT_GOAL := help

MODULES   := $(wildcard modules/*)
EXAMPLES  := $(wildcard examples/*)
BOOTSTRAP := $(wildcard bootstrap/*)
DIRS      := $(MODULES) $(EXAMPLES) $(BOOTSTRAP)

.PHONY: help init fmt fmt-check validate lint scan docs test check clean

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | \
		awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-10s\033[0m %s\n", $$1, $$2}'

init: ## Install pre-commit hooks and tflint plugins
	pre-commit install
	tflint --init --config "$(CURDIR)/.tflint.hcl"

fmt: ## Format all Terraform files
	terraform fmt -recursive

fmt-check: ## Fail if any Terraform file is not formatted
	terraform fmt -recursive -check -diff

validate: ## Run terraform validate in every module and example
	@for d in $(DIRS); do \
		echo "==> validate $$d"; \
		terraform -chdir=$$d init -backend=false -input=false >/dev/null && \
		terraform -chdir=$$d validate || exit 1; \
	done

lint: ## Run tflint in every module and example
	@for d in $(DIRS); do \
		echo "==> tflint $$d"; \
		tflint --chdir=$$d --config "$(CURDIR)/.tflint.hcl" || exit 1; \
	done

scan: ## Scan for security misconfigurations with trivy
	trivy config --severity HIGH,CRITICAL --exit-code 1 .

docs: ## Regenerate module READMEs with terraform-docs
	@for d in $(MODULES); do \
		terraform-docs --config .terraform-docs.yml $$d; \
	done

PLUGIN_CACHE := $(HOME)/.terraform.d/plugin-cache

# Tests run in parallel, each in a temporary copy of an example. A shared
# plugin cache stops every copy downloading its own AWS provider (~700 MB).
# Filling the cache first, one example at a time, keeps parallel runs from
# writing to it at once.
test: ## Run Terratest (creates real AWS resources, then destroys them)
	@mkdir -p $(PLUGIN_CACHE)
	@tmp=$$(mktemp -d) && \
		printf 'terraform {\n  required_providers {\n    aws = { source = "hashicorp/aws" }\n  }\n}\n' > $$tmp/main.tf && \
		cp examples/vpc/.terraform.lock.hcl $$tmp/ && \
		TF_PLUGIN_CACHE_DIR=$(PLUGIN_CACHE) terraform -chdir=$$tmp init -backend=false -input=false >/dev/null && \
		rm -rf $$tmp
	cd test && TF_PLUGIN_CACHE_DIR=$(PLUGIN_CACHE) go test -v -timeout 60m ./...

check: fmt-check validate lint scan ## Run every check that costs nothing

clean: ## Remove local Terraform working files
	find . -type d -name .terraform -prune -exec rm -rf {} +
	find . -type f -name '*.tfplan' -delete
