OUTPUT ?= dist/Shopkeepers-folia.jar

.PHONY: check build test

# Verify every patch in patches/ applies cleanly to the vendored upstream tree.
check:
	./scripts/check-patches.sh

# Build the Folia-enabled plugin jar (pristine export + apply patches + Gradle).
build:
	./scripts/build.sh "$(OUTPUT)"

# Fast compile + test the patched tree without packaging the full dist jar.
test:
	BUILD_TASK=:shopkeepers-main:test ./scripts/build.sh
