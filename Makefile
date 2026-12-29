SHELL := /bin/bash
CONFIG ?= debug
BUNDLE := .build/pomo.app

## Read from the plist, so the two cannot drift.
BUNDLE_ID := $(shell /usr/libexec/PlistBuddy -c "Print :CFBundleIdentifier" Resources/Info.plist)

## The Command Line Tools ship Swift Testing on no default search path, and no XCTest at all. With a
## full Xcode this is empty and `make test` is plain `swift test`.
CLT_FRAMEWORKS := /Library/Developer/CommandLineTools/Library/Developer/Frameworks
CLT_LIB := /Library/Developer/CommandLineTools/Library/Developer/usr/lib
TEST_FLAGS ?= $(shell if ! xcrun -f xctest >/dev/null 2>&1 && [ -d "$(CLT_FRAMEWORKS)" ]; then \
  printf -- '--disable-xctest -Xswiftc -F -Xswiftc %s -Xlinker -rpath -Xlinker %s -Xlinker -rpath -Xlinker %s' \
    "$(CLT_FRAMEWORKS)" "$(CLT_FRAMEWORKS)" "$(CLT_LIB)"; fi)

.PHONY: help verify arch build test fmt fmt-check lint app run shots doctor icon install uninstall \
        cask hooks clean

help: ## Show this help
	@grep -hE '^[a-zA-Z_-]+:.*?## ' $(MAKEFILE_LIST) \
	  | awk 'BEGIN {FS = ":.*?## "}; {printf "\033[36m%-12s\033[0m %s\n", $$1, $$2}'

verify: arch fmt-check lint build test ## Run every check, cheapest first

arch: ## Check the promises: no window code in the kit, no network, no permissions, quits nothing
	@./scripts/check-architecture.sh

build: ## Compile
	swift build -c $(CONFIG)

test: ## Run the tests
	swift test $(TEST_FLAGS)

fmt: ## Format the Swift sources
	swiftformat Sources Tests Package.swift

fmt-check: ## Fail if anything is unformatted
	@if command -v swiftformat >/dev/null; then swiftformat Sources Tests Package.swift --lint --quiet; \
	else echo "SKIP fmt-check (brew install swiftformat)"; fi

lint: ## Run SwiftLint
	@if command -v swiftlint >/dev/null; then swiftlint lint --quiet --strict; \
	else echo "SKIP lint (brew install swiftlint)"; fi

## The signature has no certificate behind it (ADR-0004), but Apple silicon runs nothing without one.
app: build ## Assemble .build/pomo.app
	@rm -rf "$(BUNDLE)" && mkdir -p "$(BUNDLE)/Contents/MacOS" "$(BUNDLE)/Contents/Resources"
	@cp "$$(swift build -c $(CONFIG) --show-bin-path)/pomo" "$(BUNDLE)/Contents/MacOS/pomo"
	@cp Resources/Info.plist "$(BUNDLE)/Contents/Info.plist"
	@cp -R Resources/Fonts Resources/AppIcon.icns "$(BUNDLE)/Contents/Resources/"
	@printf 'APPL????' > "$(BUNDLE)/Contents/PkgInfo"
	@codesign --force --sign - "$(BUNDLE)"
	@echo "built $(BUNDLE)"

run: app ## Build and open the app
	@open "$(BUNDLE)"

shots: app ## Draw every state of the app to .build/shots
	@"$(BUNDLE)/Contents/MacOS/pomo" shots .build/shots

doctor: app ## Say what the chosen setup would block on this Mac right now
	@"$(BUNDLE)/Contents/MacOS/pomo" doctor

icon: ## Draw Resources/AppIcon.icns from scripts/make-icon.swift
	@./scripts/make-icon.sh

install: ## Build it the way people get it and copy it into /Applications
	@$(MAKE) app CONFIG=release
	@rm -rf /Applications/pomo.app && cp -R "$(BUNDLE)" /Applications/pomo.app
	@echo "installed /Applications/pomo.app"

uninstall: ## Remove the app and its settings
	@rm -rf /Applications/pomo.app
	@rm -f "$$HOME/Library/LaunchAgents/$(BUNDLE_ID).plist"
	@defaults delete "$(BUNDLE_ID)" >/dev/null 2>&1 || true
	@echo "uninstalled"

cask: ## Install the last commit through Homebrew, open it, and remove it again
	@./scripts/check-cask.sh

hooks: ## Install the pre-commit hooks
	pre-commit install

clean: ## Remove build products
	swift package clean
