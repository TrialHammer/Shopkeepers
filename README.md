# Shopkeepers (Folia build)

This packaging repository vendors the upstream [Shopkeepers] source under
[`Shopkeepers/`](Shopkeepers/README.md) and carries local changes as a patch series
under [`patches/`](patches/). The patches add Folia support (region/entity schedulers,
per-shop-entity ticking, and a simulated-player integration test) while the upstream
source is kept pristine.

## Build

```bash
./scripts/build.sh                       # -> dist/Shopkeepers-folia.jar (dist shadowJar)
BUILD_TASK=:shopkeepers-main:test ./scripts/build.sh   # fast compile + Folia tests
```

The build exports the pristine tracked upstream tree (`HEAD:Shopkeepers`) into a
temporary directory, applies every patch in `patches/`, then runs Gradle there, so the
working tree is never modified. On a fresh checkout install the Spigot API artifacts
once with `Shopkeepers/scripts/installSpigotDependencies.sh` first.

## Layout

- `Shopkeepers/` - pristine vendored upstream source (not modified in place)
- `patches/` - local patch series applied at build time
- `scripts/build.sh` - patched build (pristine export + apply patches + Gradle)
- `dist/` - built plugin jars (ignored by git)
