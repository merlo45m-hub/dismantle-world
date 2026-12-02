# Dismantle World — Engineering Handoff & Current Status

**Baseline Commit:** `dc25429` (`main`)
**Engine:** Godot 4.7 (`scripts/` ~13.5k LOC GDScript)
**CI & Headless Verification:** Passing (`tools/gd_lint.py`, `tools/headless_smoke.gd` on VPS Godot 4.7, GitHub Actions CI `46930339319`)

---

## 1. Current Verified State
- **4 Playable Regions:** `RustBasinRegion` (32 breakables), `ChicagoRegion` (30 breakables + landmark shaders), `CraterColonyRegion` (26 breakables), and `DrownedSectorRegion` (21 breakables + `water_shimmer.gdshader`).
- **3D Art, PBR & Optimization:**
  - Procedural `FastNoiseLite` PBR normal maps, rim lighting, and world-space triplanar UVs across `ScavengerVisual.gd`, `EnemyUnit.gd`, `BreakableObject.gd`, `LootPickup.gd`, and `RegionBuilder.gd`.
  - Distance-fade LOD culling (`45m`–`140m`) and shadow-caster pruning on pickups, debris chunks, world health bars, floating text, combat telegraph rings, and world labels.
  - `MultiMeshInstance3D` batching for road lane stripes and perimeter wall pilasters, plus cached shaders (`_shader_cache`) and cached hit-flash/pulse materials.
  - Region-tuned atmospheric fog and `CPUParticles3D` weather ambiance.
- **Combat, Gadgets & Base Defense:**
  - `PlayerController.gd`: 3-hit combo + finisher shockwave, dodge i-frames (`+12` stamina evade refund) + dodge-roll animation, `MAG` loot vacuum, `ScrapGrenade`, `ScrapTripmine`, `BoltProjectile` rifle, `WASD`/gamepad left-stick/`VirtualJoystick` parity, and `arena_bounds` XZ clamping.
  - `EnemyUnit.gd`: Sensory state machine, `0.35s` attack telegraph flash, Boss Phase 2 enrage (`<= 50%` HP speed boost + crimson AoE slam), Tesla Shock stun (`apply_shock`), Thermal Burn DoT (`apply_burn`), and archetype emissive distinction.
  - `BaseTurret.gd` & `BaseSystem.gd`: In-world 3D `auto_turret` / `tesla_turret` auto-targeting + `generator`, `solar_panel`, `water_purifier`, `greenhouse`, `storage_crate`, and `steel_wall` meshes wired to HUD deploy buttons and `CraftingBench.rest_and_save()` automation ticks.
- **UI, Audio & Persistence:**
  - `HUD.gd` & `MinimapRadar.gd`: Compact top-4 `InventoryPanel`, `QuestChipLabel`, color-thresholded survival telemetry (`HUNGER | THIRST | TEMP`), upgrade-ready workbench radar beacon pulse, `ZombieHordeDirector` klaxon/banner alerts, and modal input isolation (`is_modal_open()`).
  - `AudioManager.gd`: 30ms per-SFX polyphony throttle and material-distinct `hit_wood` / `hit_metal` impact audio.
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
