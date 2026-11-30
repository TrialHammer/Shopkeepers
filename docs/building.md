# Building Shopkeepers (Folia)

The unmodified upstream source is a Git submodule at `Shopkeepers/`. All local
changes live in `patches/` and are applied to a temporary checkout of the revision
pinned by the parent repository.

## Prerequisites

- JDK 21 (the Gradle build requires it).
- A clone made with `git clone --recurse-submodules`, or run
  `git submodule update --init --recursive` from the repository root.
- Spigot API artifacts installed once on a fresh checkout:
  `Shopkeepers/scripts/installSpigotDependencies.sh`.

## Commands

```bash
make check    # verify patches apply cleanly to the pinned Shopkeepers commit
make build    # -> dist/Shopkeepers-folia.jar (:shopkeepers-dist:assemble)
make test     # fast: compile + run tests on the patched tree
```

`make build` runs `scripts/build.sh`, which:

1. Checks out the pinned upstream commit in a temporary local clone, so Gradle
   can read the upstream revision and local modifications cannot affect the build.
2. Applies every `patches/*.patch`.
3. Runs `./gradlew clean :shopkeepers-dist:assemble`.
4. Copies the resulting plugin jar to `dist/`.

## Patches

- `0001-folia-support.patch` - Folia support: region/entity schedulers, per-shop-entity
  ticking in `ShopkeeperTicker`/`EntityAI`, `SchedulerUtils`, `folia-supported: true`,
  and a simulated-player integration test.
