# Shopkeepers for Paper and Folia

Create villager or sign shops where players trade items. This is a patched build of upstream Shopkeepers, with region-safe scheduling on Folia and a build option for a single Paper release line.

## Install on 26.3

Use the [26.3 JAR build](docs/building.md#build-for-263) for Paper or Folia 26.3. Place the output in `plugins/` and restart. If replacing an existing installation, stop first and keep a copy of `plugins/Shopkeepers/`. The patched build backs up the original configuration as `config.yml.upgrade-*.bak` and rejects invalid or too-new YAML before shutting down shops on reload.

## Set up a player shop

Start with a selling shop linked to a chest. Add stock, set the prices in its editor, then try buying an item as an ordinary player. On Folia, place the shop and its containers close together. If stock or earnings cannot be accessed from the player's region, the trade is rejected without changing inventories. [Player shop setup](https://github.com/Shopkeepers/Shopkeepers-Wiki/wiki/Player-Shop-Setup)

| Command or action | Permission | Default |
| --- | --- | --- |
| `/shopkeeper help` | `shopkeeper.help` | Everyone |
| Trade with shops | `shopkeeper.trade` | Everyone |
| Use player shop types | `shopkeeper.player` | Everyone |
| Create via command | `shopkeeper.create` | OP |
| `/shopkeeper reload` | `shopkeeper.reload` | OP |

[Local build and regression](docs/building.md) · [Upstream repository](https://github.com/Shopkeepers/Shopkeepers)
