# Build Shopkeepers

## Build for 26.3

Run with JDK 25. This build only includes the adapter for Paper and Folia 26.3. It does not need local Spigot or CraftBukkit artifacts.

```bash
git submodule update --init --recursive
PAPER_ONLY=1 PAPER_ADAPTER=26_3_R1 ./scripts/build.sh dist/Shopkeepers-paper-26.3.jar
```

Use `dist/Shopkeepers-paper-26.3.jar` only on that server line.

## Build other distributions

| Goal | Command | Additional requirements |
| --- | --- | --- |
| All Paper adapters | `PAPER_ONLY=1 ./scripts/build.sh dist/Shopkeepers-paper-folia.jar` | JDK 21 for 1.21.x Paperweight setups |
| Full distribution | `make build` | JDK 21 and local Spigot/CraftBukkit artifacts |

For the full build, run `Shopkeepers/scripts/installSpigotDependencies.sh` on a fresh checkout first. Keep `JAVA_HOME` on JDK 25. If Gradle cannot detect JDK 21, set `JAVA21_HOME` to its installation directory. The full build writes `dist/Shopkeepers-folia.jar`.

## What the build patches

The build checks out the submodule commit pinned in the outer Git index into a temporary directory. It skips working-copy changes in the submodule, applies the local patches, and runs the Gradle wrapper. `make check` applies the same patch series without packaging. [Patches](../patches/)

| Patch | Purpose |
| --- | --- |
| `0001` | Folia scheduling for shop lifecycle, entity and block work, teleports, and region-owned snapshots. |
| `0002` | Java 21 launcher only for legacy Paperweight tasks, since their Codebook and ASM cannot read JDK 25 classes. |
| `0003` | Validate YAML and version markers before reload. Back up the previous configuration on upgrade. |
| `0004` | Paper-only and single-adapter distribution switches. |

## Test a Folia build

Run `make test` for the simulated scheduler and player tests. For a real-server regression, use a prepared Folia 26.3 directory with `libraries/` and an accepted `eula.txt`.

```bash
./scripts/test-folia.sh /path/to/folia/folia.jar dist/Shopkeepers-paper-26.3.jar
```

The isolated loopback server verifies villagers and sign shops in two regions, movement, queued respawn, saving and restart, plus configuration upgrade and malformed reload. No players need to connect. [Install and trade](../README.md)
