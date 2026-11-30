import com.nisovin.shopkeepers.SKShopkeepersPlugin;
import com.nisovin.shopkeepers.api.ShopkeepersAPI;
import com.nisovin.shopkeepers.api.shopkeeper.DefaultShopTypes;
import com.nisovin.shopkeepers.api.shopkeeper.admin.AdminShopCreationData;
import com.nisovin.shopkeepers.api.shopobjects.DefaultShopObjectTypes;
import com.nisovin.shopkeepers.api.shopobjects.entity.EntityShopObject;
import com.nisovin.shopkeepers.shopkeeper.AbstractShopkeeper;
import java.util.Set;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicInteger;
import org.bukkit.Bukkit;
import org.bukkit.Location;
import org.bukkit.Material;
import org.bukkit.World;
import org.bukkit.block.BlockFace;
import org.bukkit.block.data.type.Sign;
import org.bukkit.entity.EntityType;
import org.bukkit.plugin.java.JavaPlugin;

public class ShopkeepersRegression extends JavaPlugin {
    private final Set<Integer> ids = ConcurrentHashMap.newKeySet();
    private final AtomicInteger finished = new AtomicInteger();
    private final boolean restart = Boolean.parseBoolean(System.getenv("SHOPKEEPERS_RESTART"));

    @Override public void onEnable() {
        Bukkit.getGlobalRegionScheduler().runDelayed(this, global -> {
            var world = Bukkit.getWorlds().getFirst();
            this.load(world, 0);
            this.load(world, 128);
        }, 10L);
    }

    private void load(World world, int chunk) {
        Location site = new Location(world, (chunk << 4) + 4.5, -60, (chunk << 4) + 4.5);
        world.getChunkAtAsync(chunk, chunk, true).thenAccept(loaded ->
            Bukkit.getRegionScheduler().run(this, site, task -> guarded(() -> {
                world.addPluginChunkTicket(chunk, chunk, this);
                check(Bukkit.isOwnedByCurrentRegion(site), "test did not run on the owner's region");
                int other = chunk == 0 ? 128 : 0;
                check(!Bukkit.isOwnedByCurrentRegion(world, other, other), "test sites share a region");
                site.setY(world.getHighestBlockYAt(site.getBlockX(), site.getBlockZ()) + 1.0);
                if (restart) {
                    this.verifyReload(site);
                } else {
                    this.create(site);
                }
            }))
        ).exceptionally(error -> { fail(error); return null; });
    }

    private void verifyReload(Location site) {
        Bukkit.getRegionScheduler().runDelayed(this, site, task -> guarded(() -> {
            var shops = ShopkeepersAPI.getShopkeeperRegistry().getShopkeepersAtLocation(site.clone().add(3, 0, 0));
            check(shops.size() == 1, "expected one persisted shop at the moved position, got " + shops.size());
            var shop = (AbstractShopkeeper) shops.iterator().next();
            var entity = ((EntityShopObject) shop.getShopObject()).getEntity();
            check(entity != null && entity.isValid(), "saved shop did not respawn");
            check(shop.getName().equals("Folia test shop " + shop.getId()),
                    "last updated shop name was not persisted");
            var signLocation = site.clone().add(6, 0, 0);
            var signs = ShopkeepersAPI.getShopkeeperRegistry().getShopkeepersAtLocation(signLocation);
            check(signs.size() == 1 && signs.iterator().next().getShopObject().isSpawned()
                    && signLocation.getBlock().getBlockData() instanceof Sign,
                    "saved sign shop was not restored");
            this.pass(shop.getId(), "reload");
        }), 50L);
    }

    private void create(Location from) throws Exception {
        var plugin = SKShopkeepersPlugin.getInstance();
        var registry = plugin.getShopkeeperRegistry();
        var data = AdminShopCreationData.create(null, DefaultShopTypes.ADMIN_REGULAR(),
                DefaultShopObjectTypes.LIVING().get(EntityType.VILLAGER), from, null);
        var shop = registry.createShopkeeper(data);
        var signLocation = from.clone().add(6, 0, 0);
        var sign = registry.createShopkeeper(AdminShopCreationData.create(null,
                DefaultShopTypes.ADMIN_REGULAR(), DefaultShopObjectTypes.SIGN(), signLocation, BlockFace.UP));
        check(sign.isValid() && signLocation.getBlock().getBlockData() instanceof Sign,
                "sign shop did not spawn");
        var object = (EntityShopObject) shop.getShopObject();
        Bukkit.getRegionScheduler().runDelayed(this, from, task -> guarded(() -> {
            var entity = object.getEntity();
            check(entity != null && entity.isValid(), "created village shop did not spawn");
            check(registry.getShopkeeperByEntity(entity) == shop, "entity was not registered after spawning");
            var to = from.clone().add(3, 0, 0);
            shop.teleport(to, null);
            Bukkit.getRegionScheduler().runDelayed(this, to, moved -> guarded(() -> {
                var movedEntity = object.getEntity();
                check(movedEntity != null && movedEntity.isValid(), "moved entity is invalid");
                check(movedEntity.getLocation().getBlockX() == to.getBlockX(), "entity did not move to shop position");
                var spawner = registry.getShopkeeperSpawner();
                spawner.despawnShopkeeper(shop);
                spawner.spawnChunkShopkeepers(shop.getChunkCoords(), "test", candidate -> candidate == shop, false);
                Bukkit.getRegionScheduler().runDelayed(this, to, respawned -> guarded(() -> {
                    var fresh = object.getEntity();
                    check(fresh != null && fresh != movedEntity && fresh.isValid(), "queued shop did not respawn");
                    check(registry.getShopkeeperByEntity(fresh) == shop, "respawned object was not registered");
                    shop.setName("Folia test shop " + shop.getId());
                    shop.save();
                    // Bypass break events to exercise periodic recovery of a block shop.
                    signLocation.getBlock().setType(Material.AIR, false);
                    Bukkit.getRegionScheduler().runDelayed(this, signLocation, checked -> guarded(() -> {
                        check(signLocation.getBlock().getBlockData() instanceof Sign,
                                "sign shop did not tick and restore its block");
                        this.pass(shop.getId(), "create/move/queued respawn/sign tick");
                    }), 230L);
                }), 30L);
            }), 30L);
        }), 15L);
    }

    private void pass(int id, String caseName) {
        check(ids.add(id), "duplicate shop id " + id);
        getLogger().info("REGRESSION OK shop=" + id + " " + caseName);
        if (finished.incrementAndGet() == 2) getLogger().info("REGRESSION ALL PASS");
    }

    private void guarded(CheckedRunnable action) {
        try {
            action.run();
        } catch (Throwable error) {
            fail(error);
        }
    }

    private void fail(Throwable error) {
        getLogger().log(java.util.logging.Level.SEVERE, "REGRESSION FAILED", error);
    }

    private static void check(boolean condition, String message) {
        if (!condition) throw new AssertionError(message);
    }

    @FunctionalInterface private interface CheckedRunnable { void run() throws Exception; }
}
