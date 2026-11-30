OUTPUT ?= dist/Shopkeepers-folia.jar

.PHONY: check build test

# Verify every patch in patches/ applies cleanly to the pinned upstream commit.
check:
	./scripts/check-patches.sh

# Build the Folia-enabled plugin jar (temporary checkout + patches + Gradle).
build:
	./scripts/build.sh "$(OUTPUT)"

# Fast compile + test the patched tree without packaging the full dist jar.
test:
	BUILD_TASK=:shopkeepers-main:test ./scripts/build.sh
