# Building Shopkeepers (Folia)

The upstream source is vendored unmodified under [`../Shopkeepers/`](../Shopkeepers/).
All local changes live in `patches/` and are applied to a throwaway export of
`HEAD:Shopkeepers` at build time, so the working tree is never modified.

## Prerequisites

- JDK 21 (the Gradle build requires it).
- Spigot API artifacts installed once on a fresh checkout:
  `Shopkeepers/scripts/installSpigotDependencies.sh`.

## Commands

```bash
make check    # verify patches apply cleanly to HEAD:Shopkeepers
make build    # -> dist/Shopkeepers-folia.jar (:shopkeepers-dist:assemble)
make test     # fast: compile + run tests on the patched tree
```

`make build` runs `scripts/build.sh`, which:

1. `git archive HEAD:Shopkeepers` into a temporary directory,
2. initialises a throwaway git repo there (Gradle reads the version from `git rev-parse`),
3. applies every `patches/*.patch`,
4. runs `./gradlew clean :shopkeepers-dist:assemble`,
5. copies the resulting plugin jar to `dist/`.

## Patches

- `0001-folia-support.patch` - Folia support: region/entity schedulers, per-shop-entity
  ticking in `ShopkeeperTicker`/`EntityAI`, `SchedulerUtils`, `folia-supported: true`,
  and a simulated-player integration test.
