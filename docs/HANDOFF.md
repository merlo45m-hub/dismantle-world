# Dismantle World — Engineering Handoff & Current Status

**Baseline Commit:** `a42abf6`+ (`main`, all 5 categories of `next_1000_mcp_plan_v5.md` verified with zero leaks / zero script errors)
**Engine:** Godot 4.7 (`scripts/` GDScript)
**CI & Headless Verification:** Passing (`tools/gd_lint.py`, full-repo `--check-only` sweep, `tools/headless_smoke.gd` on VPS Godot 4.7)

---

## 1. Current Verified State
- **4 Playable Regions:** `RustBasinRegion` (30–32 breakables + East Salvage Annex), `ChicagoRegion` (25 breakables + Loop Transit Checkpoint + landmark shaders), `CraterColonyRegion` (25 breakables + North-East Reactor Vault), and `DrownedSectorRegion` (28 breakables + West Pier Salvage Cache + `water_shimmer.gdshader`).
- **Modular Architecture:** Extracted [WorldBaseStructures.gd](file:///data/data/com.termux/files/home/dismantle-world/scripts/world/WorldBaseStructures.gd), [WorldCoastalProps.gd](file:///data/data/com.termux/files/home/dismantle-world/scripts/world/WorldCoastalProps.gd), and [SurvivalOverlayPanel.gd](file:///data/data/com.termux/files/home/dismantle-world/scripts/ui/SurvivalOverlayPanel.gd) from `RegionBuilder.gd` and `HUD.gd`.
- **3D Art, PBR & Optimization:**
  - Procedural `FastNoiseLite` PBR normal maps, rim lighting, and world-space triplanar UVs across `ScavengerVisual.gd` (with hit-react recoil & sprint lean), `EnemyUnit.gd`, `BreakableObject.gd`, `LootPickup.gd`, and `RegionBuilder.gd`.
  - Distance-fade LOD culling (`45m`–`140m`) and shadow-caster pruning on pickups, debris chunks, world health bars, floating text, combat telegraph rings, and world labels.
  - `MultiMeshInstance3D` batching for road lane stripes and perimeter wall pilasters, plus cached shaders (`_shader_cache`) and cached hit-flash/pulse materials.
  - Region-tuned atmospheric fog and `CPUParticles3D` weather ambiance.
- **Combat, Gadgets & Base Defense:**
  - `PlayerController.gd`: 3-hit combo + finisher shockwave, dodge i-frames + **Perfect Evade** stamina refund & `1.65x` **Counter-Strike** (`0.04s` hitstop), combo streak salvage yield bonus (`>= 4` streak), `MAG` loot vacuum, `ScrapGrenade`, `ScrapTripmine` (`[CORR]` corrosion), `BoltProjectile` rifle, `WASD`/gamepad/`VirtualJoystick` parity, and `arena_bounds` XZ clamping.
  - `EnemyUnit.gd`: Sensory state machine, `0.35s` attack telegraph flash, Phase 2 boss shockwave + ranged barrage / minion summon, heavy/counter guaranteed stagger, `[SHOCK]` + `[BURN]` **Overload** combo, `[CORR]` 1.25x vuln, and archetype emissive distinction.
  - `BaseTurret.gd` & `BaseSystem.gd`: In-world 3D `auto_turret` / `tesla_turret` auto-targeting + `generator`, `solar_panel`, `water_purifier`, `greenhouse`, `storage_crate`, and `steel_wall` meshes, `collect_storage()`, and `CraftingBench.rest_and_save()` ticks.
- **Systems, Traders, Events & Persistence:**
  - All 10 core autoloads (`WorldProgression`, `QuestSystem` multi-act chaining, `NeedsSystem`, `InfectionSystem`, `CraftingSystem` batch craft + POI blueprint unlocks, `NPCSystem` faction-discounted camp trading, `FactionSystem`, `EventSystem` dynamic supply drops, `BaseSystem`, `SaveSystem`) active and verified in `headless_smoke.gd`.
  - `AudioManager.gd`: 30ms per-SFX polyphony throttle, combat/overload/supply_drop/trade cues, and `set_combat_intensity()` dynamic ambient scaling.
  - `SaveSystem.gd`: 3-slot atomic `.tmp` saves and `title_screen.gd` profile previews for all 4 regions.

---

## 2. Verification & Workflow Commands

### Local Pre-Push Lint
```bash
python3 tools/gd_lint.py
```

### Headless End-to-End Smoke Suite (VPS Godot 4.7)
```bash
ssh -o ConnectTimeout=5 -o BatchMode=yes -p 2222 root@10.9.0.1 \
  'cd /root/dismantle-world && git pull --ff-only && timeout 30 /usr/local/bin/godot --headless --path . -s res://tools/headless_smoke.gd'
```
`tools/headless_smoke.gd` boots `res://scenes/main/main.tscn`, tests `BreakableObject.hit()` (deflect + crit + destroy + `LootPickup`), crafting (`grenade`, `tripmine`, `smelt`, `rifle`), `ToolSystem.install_mod()`, `CraftingBench.rest_and_save()`, `EnemyUnit` burn/damage, `PlayerController` combat + `arena_bounds` clamping + 30-frame soak, `BaseTurret` spawning, `QuestSystem`, `PointOfInterest.discover()`, `LinkTower.activate()`, `TransportHub.try_repair()`, `WorldHopManager.request_hop()`, and mounting all 4 regions (`SMOKE_PASS`).

### GitHub Actions CI & Android APK
- Pushing to `main` triggers `.github/workflows/` (`Validate Project` + `Build Android APK`).
- Latest verified APK run: `gh run download 46930339319` (`dc25429`).

---

## 3. Recommended Next Priorities
1. **Modularize Large Scripts:** Extract helpers from `scripts/world/RegionBuilder.gd` (~2.7k LOC) and `scripts/ui/HUD.gd` (~1.5k LOC) into focused modules.
2. **Biome & Boss Depth:** Add interior bunker sub-zones, distinct multi-phase boss attacks per region, and packed UV texture atlases for `assets/models/`.
3. **Startup Hygiene:** Trace the single remaining engine `!is_inside_tree()` `can_process` warning logged on Android boot.
