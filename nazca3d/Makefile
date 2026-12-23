MAKEFLAGS += --no-print-directory

.DEFAULT_GOAL := help

.PHONY: build build-linux check clean fmt help lint quality run setup test

help: ## Show available targets
	@echo "nazca3d - Available targets"
	@echo ""
	@grep -hE '^[a-zA-Z_-]+:.*## ' $(MAKEFILE_LIST) \
		| sort \
		| awk 'BEGIN {FS = ":.*## "} {printf "  %-15s %s\n", $$1, $$2}'

setup: ## Check that fpc is on PATH
	@../.make/setup.sh

build: ## Debug build into target/debug/
	@../.make/build.sh

build-linux: ## Release build for Linux into target/release/
	@../.make/build-linux.sh

ifneq ($(filter run,$(MAKECMDGOALS)),)
  RUN_ARGS := $(filter-out build build-linux check clean fmt help lint quality run setup test,$(MAKECMDGOALS))
  ifneq ($(RUN_ARGS),)
    $(foreach a,$(RUN_ARGS),$(eval $(a):;@:))
  endif
endif

run: ## Run the debug program (e.g. make run 5 or make run ARGS="...")
	@../.make/run.sh $(strip $(RUN_ARGS) $(ARGS))

test: ## Compile and run tests
	@../.make/test.sh

check: ## Compile with warnings as errors
	@../.make/check.sh

lint: ## Compile with warnings and hints as errors
	@../.make/lint.sh

fmt: ## Format with ptop
	@../.make/fmt.sh

quality: ## fmt + lint + test
	@../.make/quality.sh

clean: ## Remove target/
	@../.make/clean.sh
