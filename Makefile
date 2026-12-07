OPA ?= opa
CONFTEST ?= conftest

.PHONY: help
help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-15s\033[0m %s\n", $$1, $$2}'

.PHONY: fmt
fmt: ## Format all Rego source
	$(OPA) fmt -w policies
	python3 scripts/extract-gatekeeper-rego.py /tmp/gk-rego
	$(OPA) fmt -w /tmp/gk-rego

.PHONY: test
test: ## Run the Rego unit tests
	$(OPA) test policies -v

.PHONY: check
check: ## Run every offline check: format, types, tests, examples, honesty
	$(OPA) fmt --fail --list policies
	$(OPA) check policies
	$(OPA) test policies
	python3 scripts/extract-gatekeeper-rego.py /tmp/gk-rego
	$(OPA) fmt --fail --list /tmp/gk-rego
	$(OPA) check /tmp/gk-rego
	python3 tests/validate.py
	CONFTEST=$(CONFTEST) bash scripts/check-examples.sh

.PHONY: install
install: ## Install Gatekeeper templates and constraints into the cluster in ~/.kube/config
	kubectl apply -f gatekeeper/templates/
	kubectl apply -f gatekeeper/constraints/

.PHONY: violations
violations: ## Show current Gatekeeper violations in the cluster
	kubectl get k8srequiredlabels,k8sblocklatestimage,k8srequireresourcelimits,k8sdenyprivileged -A -o json | python3 -c "import json,sys; [print(v['kind'], v['metadata']['name'], v.get('status',{}).get('totalViolations',0)) for v in json.load(sys.stdin)['items']]"
