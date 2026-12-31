BLOOD_TOOLCHAIN ?= 0.0.26
ifeq ($(origin BLOOD), undefined)
BLOOD := $(shell \
	path_blood=$$(command -v blood 2>/dev/null || true); \
	path_ver=$$(if [ -n "$$path_blood" ]; then "$$path_blood" --version 2>/dev/null || true; fi); \
	if [ -n "$$path_blood" ] && printf '%s\n' "$$path_ver" | awk -v want="$(BLOOD_TOOLCHAIN)" 'NR == 1 && $$1 == "blood" && $$2 == want { ok = 1 } END { exit !ok }'; then \
		echo "$$path_blood"; \
	elif [ -x "$(HOME)/.blood/toolchains/v$(BLOOD_TOOLCHAIN)/blood" ]; then \
		echo "$(HOME)/.blood/toolchains/v$(BLOOD_TOOLCHAIN)/blood"; \
	elif [ -n "$$path_blood" ]; then \
		echo "$$path_blood"; \
	else \
		echo "$(HOME)/.blood/bin/blood"; \
	fi)
endif
export BLOOD_JOBS ?= 2
export BLOOD_TOOLCHAIN

.PHONY: help check lint test fuzz compile-fail verify

help: ## List build, lint, property/fuzz verification, and compile-fail targets
	@grep -E '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) | awk 'BEGIN {FS = ":.*?## "}; {printf "  %-13s %s\n", $$1, $$2}'

check: ## Type-check and capability-check all Blood packages
	$(BLOOD) check

lint: ## Run Blood linter across all packages
	$(BLOOD) lint

test: ## Run unit and pkg/verify property tests
	$(BLOOD) test

fuzz: ## Run VM shrinking fuzz targets
	$(BLOOD) test --fuzz 100 pkg/kinematics

compile-fail: ## Confirm private struct fields are rejected outside their modules
	BLOOD=$(BLOOD) ./scripts/test-compile-fail.sh

verify: check lint test fuzz compile-fail ## Run full verification suite
