# Building Shopkeepers (Folia)

The unmodified upstream source is a Git submodule at `Shopkeepers/`. All local
changes live in `patches/` and are applied to a temporary checkout of the revision
pinned by the parent repository.

## Prerequisites

- JDK 25 to run Gradle and build the Minecraft 26.x adapters.
- JDK 21 for Paperweight setup of the Minecraft 1.21.x dev bundles. Gradle
  can use a detected installation, or set `JAVA21_HOME` to its installation
  directory. Keep `JAVA_HOME` pointing at JDK 25.
- A clone made with `git clone --recurse-submodules`, or run
  `git submodule update --init --recursive` from the repository root.
- Spigot and CraftBukkit build artifacts installed once on a fresh checkout:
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
- `0002-use-java-21-for-legacy-paperweight.patch` - Run the 1.21.x dev bundles'
  setup with Java 21, so their older Codebook/ASM does not read JDK 25 classes.
  The Minecraft 26.x adapters keep their Java 25 toolchain.
- `0003-fix-folia-shop-lifecycle.patch` - Run shop activation and spawning on the
  owning region, use async teleports on Folia, restore ticking for block shops,
  and route delayed player interactions through their entity schedulers. Save
  snapshots are collected on the shop's region before the global writer uses them.

## Folia regression

`make test` runs the simulated scheduler and player tests. To run the separate
server test, use a previously started Folia server directory with `libraries/`
and an accepted `eula.txt`:

```bash
./scripts/test-folia.sh /path/to/folia/folia.jar dist/Shopkeepers-folia.jar
```

The script starts a disposable server on loopback. It checks village shop
creation, movement, queued respawn, sign shop recovery, and persistence across a
restart in two distinct regions. It does not require connected players.

On Folia, a player shop trade is rejected before inventory changes if a stock or
earnings container cannot be accessed in the player's current region. Keep the
shop and its containers together for trading.
