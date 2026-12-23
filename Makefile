MAKEFLAGS += --no-print-directory

.DEFAULT_GOAL := help

.PHONY: build build-linux check clean fmt help lint quality run setup test

help: ## Show available targets
	@$(MAKE) -C nazca3d help

setup: ## Check that fpc is on PATH
	@$(MAKE) -C nazca3d setup

build: ## Debug build into target/debug/
	@$(MAKE) -C nazca3d build

build-linux: ## Release build for Linux into target/release/
	@$(MAKE) -C nazca3d build-linux

run: ## Run the debug program
	@$(MAKE) -C nazca3d run

test: ## Compile and run tests
	@$(MAKE) -C nazca3d test

check: ## Compile with warnings as errors
	@$(MAKE) -C nazca3d check

lint: ## Compile with warnings and hints as errors
	@$(MAKE) -C nazca3d lint

fmt: ## Format with ptop
	@$(MAKE) -C nazca3d fmt

quality: ## fmt + lint + test
	@$(MAKE) -C nazca3d quality

clean: ## Remove target/
	@$(MAKE) -C nazca3d clean
