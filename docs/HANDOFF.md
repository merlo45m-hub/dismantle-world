# Dismantle World — Engineering Handoff & Current Status

**Baseline Version:** `v3.7.0` (`main`, 2026-12-07). Work is tracked via [DEV_LOOP.md](DEV_LOOP.md) and verified through CI (`Godot 4.7.2-stable`) + Lean 4 `verified-core` (`con-leche`).
**Engine:** Godot 4.7 (`scripts/` GDScript)
**CI & Headless Verification:** `tools/gd_lint.py`, `--check-only`, `tests/smoke_test.gd`, `tools/headless_smoke.gd`, `tests/gameplay_verification.gd` (Phases 1–39), and `.github/workflows/verified-core.yml` (26 Lean 4 theorems + differential vectors) all run on CI.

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
  - `SaveSystem.gd`: 3-slot atomic `.tmp` saves and `title_screen.gd` profile previews for all 4 regions. `touch_opacity` persists across sessions; first-run players get a counter-strike onboarding hint.
- **Characters & 3D Pipeline (2026-12-02):**
  - `CharacterModelLoader.gd`: optional MPFB2 `.glb` character loading with procedural `ScavengerVisual` fallback.
  - `tools/generate_characters.py`: Blender generator for rigged characters; 4 character GLBs plus the zombie GLB roster, with `BoneAttachment3D` hooks for held tools.
  - `GaussianSplat4D.gd`: splat renderer used for LinkTower effects, regional anomalies and TransportHub auras.
  - `AudioManager.gd`: player leaks on exit fixed.
- **Sensory & Combat Scaling:** `SensorySystem` gunshot noise wiring, default `vision_range`, and attack reach/speed scaled from `ToolSystem`.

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

### Headless Gameplay Suite (VPS Godot 4.7)
```bash
ssh -o ConnectTimeout=5 -o BatchMode=yes -p 2222 root@10.9.0.1 \
  'cd /root/dismantle-world && git pull --ff-only && timeout 180 /usr/local/bin/godot --headless --path . -s res://tests/gameplay_verification.gd'
```

### GitHub Actions CI & Android APK
- Pushing to `main` triggers `.github/workflows/` (`Validate Project` + `Build Android APK`).
- Latest verified APK run: `gh run download 46930339319` (`dc25429`).

---

## 3. Recommended Next Priorities
1. **Expand Interior Sub-Zones:** Add coastal pump-house and crater reactor vault interior scenes on top of `WorldHopManager.enter_subzone()` / `SubZonePortal`.
2. **Packed UV Texture Atlases & Asset Cleanup:** Deduplicate legacy Chicago GLB models, update `art_deco_crown.gdshader` / `bean_reflective.gdshader` env map, and extend `generate-assets.yml`.
3. **Modularize Remaining Large Scripts:** Split `RegionBuilder.gd` catalog tables into `RegionAssetCatalog.gd` and extract remaining modal wiring from `HUD.gd`.
4. **ZombieHordeDirector Prefab Pipeline:** Build lightweight enemy scene templates or wire `ZombieHordeDirector` through the enemy factory for the 15s extraction defense sequence.
