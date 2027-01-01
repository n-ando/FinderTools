# FinderZIP — icon & app build
# Thin wrapper over scripts/build.sh. Run `make help` for details.

BUILD := ./scripts/build.sh
SUBDIRS := AnyToPDF FinderZIP NewMD NewText NewTerminal NewVSCode Shlink

.PHONY: all icons icns icon car apps clean cache-reset help

all: ## Rebuild everything: icns -> icon -> car -> apps
	@set -e; mkdir -p apps; \
	for dir in $(SUBDIRS); do \
		$(MAKE) -C $$dir all; \
		cp -R $$dir/build/apps/*.app apps/; \
	done

# Makefile に追加
dmg: all ## Build all apps and package them into dist/FinderTools-<ver>.dmg
	./scripts/make_dmg.sh

icons: ## Rebuild icons only (icns + icon + car)
	@for dir in $(SUBDIRS); do \
		$(MAKE) -C $$dir icons; \
	done

icns: ## Generate legacy .icns from master_1024.png
	@for dir in $(SUBDIRS); do \
		$(MAKE) -C $$dir icns; \
	done

icon: ## Assemble Icon Composer .icon bundles from SVG + json
	@for dir in $(SUBDIRS); do \
		$(MAKE) -C $$dir icon; \
	done

car: ## Compile Assets.car from the .icon bundles (actool)
	@for dir in $(SUBDIRS); do \
		$(MAKE) -C $$dir car; \
	done

apps: ## Duplicate the template app and install icons
	@set -e; mkdir -p apps; \
	for dir in $(SUBDIRS); do \
		$(MAKE) -C $$dir apps; \
		cp -R $$dir/build/apps/*.app apps/; \
	done

clean: ## Remove the build/ directory
	@for dir in $(SUBDIRS); do \
		$(MAKE) -C $$dir clean; \
	done
	rm -rf apps dist Progress/build

cache-reset: ## Restart Dock & Finder to flush the icon cache
	@for dir in $(SUBDIRS); do \
		$(MAKE) -C $$dir cache-reset; \
	done

help: ## Show this help
	@grep -E '^[a-zA-Z_-]+:.*?## .*$$' $(MAKEFILE_LIST) \
		| awk 'BEGIN{FS=":.*?## "}{printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

.PHONY: test-progress
test-progress: ## Test GUI events and Automator workflows with local fixtures
	@mkdir -p Progress/build
	@swiftc -module-cache-path "$(CURDIR)/Progress/build/cache" Progress/Job.swift Progress/JobTests.swift -o Progress/build/JobTests
	@Progress/build/JobTests
	@python3 -B Progress/test.py
	@python3 -B Progress/test-pdf.py

.PHONY: test-cask
test-cask: ## Check generated Homebrew Cask metadata offline
	@python3 -B scripts/test_cask.py
