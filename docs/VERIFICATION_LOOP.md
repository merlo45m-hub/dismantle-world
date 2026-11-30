# Continuous Verification Loop

Every gameplay, asset, or UI change in **Dismantle World** must pass this closed feedback loop before being considered complete.

---

## Single Sources of Truth (Law)
1. **Gameplay & Progression:** [docs/GDD.md](GDD.md)
2. **Visuals & Budgets:** [docs/ART_BIBLE.md](ART_BIBLE.md)
3. **Writing & UI Copy:** [docs/ANTI-SLOP.md](ANTI-SLOP.md)

No code change may contradict these three documents without updating them first.

---

## Two-Tier Verification Architecture

To eliminate the cycle latency and battery overhead of constant Android APK recompilation and wireless deployment during active development, the workflow is split into two explicit tiers:

```
+-----------------------------------------------------------------------------+
| TIER 1: ACTIVE DEVELOPMENT LOOP (Headless VPS & Godot MCP Server)            |
| - Scene & Script Inspection: Godot MCP (scene_manage, script_manage, etc.)   |
| - Headless Project Test Gate: Godot MCP project_manage (action: "test")      |
| - Simulation Test Harness: tests/gameplay_verification.gd (219+ assertions) |
| - Execution Latency: ~2.5 seconds (zero APK compilation or ADB transfer)    |
+-----------------------------------------------------------------------------+
                                       |
                   (Milestone Complete & Tests 100% Green)
                                       v
+-----------------------------------------------------------------------------+
| TIER 2: RELEASE BUILD & PHYSICAL HARDWARE GATE (Milestone Releases Only)     |
| - Headless APK Compilation on Linux VPS build server                        |
| - Wireless ADB stream install (127.0.0.1:5555)                              |
| - Activity launch: com.merlo45.dismantleworld/.GodotAppLauncher             |
| - Hardware Telemetry: live screencap + logcat grep for zero script errors    |
+-----------------------------------------------------------------------------+
```

---

## The 4-Stage Closed Loop

```
[Edit Code / Scene / MCP Tool]
        |
        v
[Stage 1: Headless Syntax & Godot MCP Check] --(fail)--> [Fix & Re-run]
        | (pass)
        v
[Stage 2: Headless Gameplay Verification Suite] --(fail)--> [Fix & Re-run]
        | (pass: 219+ assertions green on VPS in 2.5s)
        v
[Stage 3: Commit & Push -> GitHub Actions CI] --(fail)--> [Fix & Re-run]
        | (pass)
        v
[Stage 4: Milestone Release Only: APK Export -> Device ADB -> Zero Logcat]
        | (pass)
        v
[DONE]
```

### Stage 1 — Syntax & Asset Import Gate
```bash
godot --headless --path . --editor --quit
godot --headless --path . --check-only --quit
```
Fails on any GDScript parse error, missing resource path, or broken `.tscn` reference.

### Stage 2 — End-to-End Gameplay Simulation
```bash
godot --headless --path . --script res://tests/gameplay_verification.gd
```
Boots `main.tscn` in a live headless `SceneTree` and verifies:
* All 5 autoloads (`AudioManager`, `SaveSystem`, `InventoryManager`, `WorldProgression`, `WorldHopManager`) are active.
* Region 1 (`RustBasin`) spawns all 20 breakables, 2 enemies, Workbench, and Armored Rail Tram.
* Tier 1 strikes deflect off Tier 4 tanks with 0 damage.
* Tier 1 crates break and record destruction in the region-scoped 64m chunk bitset.
* Player damage, dodge invulnerability frames, and Workbench rest healing work.
* Full Tier 1 -> Tier 6 crafting upgrade ladder succeeds.
* Region 2, Region 3, and Orbital Extraction remain locked until transport repairs complete.
* World-hopping mounts `DrownedSector` and `CraterColony` cleanly and triggers extraction victory.
* Reloading Region 1 respects persisted destruction bitsets (19 remaining breakables instead of 20).

### Stage 3 — GitHub Actions CI
Defined in [.github/workflows/ci.yml](../.github/workflows/ci.yml). Runs Stages 1 and 2 on every push/PR to `main`, then exports and uploads `dismantle_world_android_apk`.

### Stage 4 — Android Device Smoke Check
After exporting the APK on the VPS:
```bash
adb install -r dismantle_world.apk
adb shell monkey -p com.merlo45.dismantleworld -c android.intent.category.LAUNCHER 1
adb shell pidof com.merlo45.dismantleworld
adb logcat -d -s godot:E
```
Zero `godot:E` errors and a live process ID are required before marking a device deploy complete.
