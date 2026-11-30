# Shopkeepers (Folia build)

This packaging repository pins the upstream [Shopkeepers](https://github.com/Shopkeepers/Shopkeepers)
as a Git submodule at `Shopkeepers/` and keeps local changes in [`patches/`](patches/).
The Folia support patch includes region/entity scheduling and simulated-player tests.
The legacy Paperweight toolchain fix is kept in a separate build patch.

## Build

Use JDK 25 for Gradle. Full builds also need JDK 21 for legacy Paper dev
bundles. Set `JAVA21_HOME` if Gradle does not already detect a JDK 21.
See [build prerequisites](docs/building.md#prerequisites).

```bash
git submodule update --init --recursive
./scripts/build.sh                       # -> dist/Shopkeepers-folia.jar (dist shadowJar)
BUILD_TASK=:shopkeepers-main:test ./scripts/build.sh   # fast compile + Folia tests
```

The build checks out the pinned submodule commit in a temporary directory, applies
every patch in `patches/`, then runs Gradle there. It ignores any local changes in the
submodule. Before building on a fresh checkout, install the Spigot and CraftBukkit artifacts
with `Shopkeepers/scripts/installSpigotDependencies.sh`.

## Layout

- `Shopkeepers/` - pinned Git submodule for the unmodified upstream source
- `patches/` - local patch series applied at build time
- `scripts/build.sh` - patched build (temporary checkout + patches + Gradle)
- `dist/` - built plugin jars (ignored by git)
