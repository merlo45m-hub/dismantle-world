# World-Hopping Dismantle Game Design Document (GDD)

## 1. Overview
A 3D top-down action RPG built in Godot 4 for Android. The player survives in a fragmented post-collapse world by breaking down environmental objects for materials, crafting tools, and restoring broken transport links to travel between distinct planetary regions.

---

## 2. World-Hopping Structure & Regional Gating

The game world divides into three distinct zones connected strictly through repairable transport nodes. Players cannot enter the next zone until they scavenge regional tech, meet repair milestones, and defeat the gatekeeper obstacle.

```
+-----------------------------------------------------------------------+
| ZONE 1: RUST BASIN (Classic Retro-Industrial)                        |
| Environment: Abandoned train depots, brick factories, scrapyards.     |
| Starting Tool Tier: Crude Crowbar (Hardness 1-2).                     |
| Scavenged Tech: Heavy Induction Motor, High-Amp Switchgear.           |
+-----------------------------------------------------------------------+
                                  |
               [TRANSPORT 1: Armored Rail Tram]
               Milestone: Clear collapsed tunnel + rebuild tram engine.
               Requires: 40 Scrap Steel, 12 Copper Coils, Motor Assembly.
                                  v
+-----------------------------------------------------------------------+
| ZONE 2: DROWNED SECTOR (Flooded Sci-Fi Ruins)                         |
| Environment: Submerged skyscrapers, rusted cargo hulls, oil platforms.|
| Mid Tool Tier: Pneumatic Breaker & Plasma Cutter (Hardness 3-4).      |
| Scavenged Tech: Titanium Pressure Ballast, Ceramic Turbine Core.      |
+-----------------------------------------------------------------------+
                                  |
               [TRANSPORT 2: Sealed Cargo Submersible]
               Milestone: Drain flooded drydock + install hull plating.
               Requires: 25 Titanium Plates, 8 Hydraulic Pumps, Turbine.
                                  v
+-----------------------------------------------------------------------+
| ZONE 3: CRATER COLONY (Derelict Exo-Habitat)                          |
| Environment: Shattered geodesic domes, rover yards, reactor core.     |
| High Tool Tier: Thermal Lance & Heavy Disassembler (Hardness 5-6).    |
| Endgame Tech: Quantum Beacon, Fusion Starter Cell.                    |
+-----------------------------------------------------------------------+
                                  |
               [EXTRACTION: Orbital Shuttle Carrier]
               Final Goal: Launch escape craft off-world.
```

---

## 3. Core Dismantle Mechanics

### Material Hardness Table

| Hardness Level | Material Types | Required Tool Tier | Sample Objects | Drops |
|---|---|---|---|---|
| **1: Fragile** | Glass, rotting wood, cardboard, plastic crates | Tier 1 (Crude Crowbar) | Office chairs, cardboard pallets, windows | Wood chips, plastic scrap |
| **2: Soft Metal** | Copper pipe, chain link, tin sheet, appliances | Tier 1 (Iron Crowbar +1) | Chain fences, refrigerators, light fixtures | Scrap iron, copper wire |
| **3: Heavy Wood & Stone** | Hardwood timber, brick walls, asphalt, stone walls | Tier 2 (Reinforced Sledge) | Brick chimneys, wooden cabins, gravestones | Stone chunks, treated lumber |
| **4: Structural Steel** | I-beams, car frames, sheet plating, fuel tanks | Tier 3 (Pneumatic Cutter) | Sedans, steel barriers, shipping containers | High-tensile steel, rubber |
| **5: Reinforced Composite** | Ballistic glass, blast doors, hull armor | Tier 4 (Plasma Torch) | Vault doors, naval bulkheads, sub rudders | Titanium plates, ceramic fiber |
| **6: Exotic Alloys** | Reactor shielding, rover chassis, solar conduits | Tier 5 (Thermal Lance) | Mech frames, dome struts, reactor containment | Superconductor wire, fusion cells |

### Hardness Rule
When weapon strike hardness < target object hardness:
* Deal zero structural damage.
* Play deflection metallic ping sound.
* Spawn blunt deflection spark particle.
* Display numeric hint: `"Requires Hardness Tier X"`.

---

## 4. Persistent Destruction & Memory Budget (Android Target)

Android systems kill processes exceeding memory ceilings. The world uses chunk-based loading with bitfield destruction masks.

### A. The 64m Chunk Grid
* The open world breaks into 64m x 64m coordinate sectors `(Chunk_X, Chunk_Z)`.
* Only active chunk + 8 immediate neighbors load into memory (3x3 active ring).
* As player moves past a chunk border, trailing chunks unload immediately.

### B. Bitset Save System
* Every breakable object within a chunk has a fixed local 16-bit integer ID (`0` to `N`).
* When an object breaks, set the corresponding bit index in the chunk's `BitMap` or `PackedByteArray`.
* Saving: Save data contains only chunk coordinates and active bitmasks. An entire zone with 20,000 destructible objects packs into under 80 KB of save data.
* Loading: On chunk instantiation, iterate the bitmask. If bit `i` is 1, call `queue_free()` on node `i` before rendering the initial frame.

---

## 5. Mobile Touch Controls & HUD

* **Left Screen Area:** Virtual analog stick (360-degree movement) + live `MinimapRadar` (expands from 13m to 24m scan radius when the regional **Link Tower** is activated).
* **Right Screen Area:**
  * **SMASH Button:** Tap or hold to continuously swing the equipped dismantle tool; auto-faces the highlighted target within range.
  * **DODGE Button:** Initiates a 0.24s dash with 0.28s invulnerability frames.
  * **BOMB Button:** Throws a `ScrapGrenade` (AoE 4.8m blast, +1 effective hardness tier).
  * **FIRE Button:** Unlocked after crafting the **Scrap Rifle** at a Workbench; fires high-velocity scrap bolts at the nearest enemy.
* **Auto-Magnetic Pickup:** Dropped materials gravitate toward the player within 3.8m (7.5m with `Magnet Coil`). Medkits restore `+35 HP` on contact.

---

## 6. Workbench Upgrades, Perks & Combat
* **Tool Tiers (1–6):** Crude Crowbar -> Iron Crowbar -> Reinforced Sledge -> Pneumatic Cutter -> Plasma Torch -> Thermal Lance.
* **Passive Perks:** `Turbo Boots` (+25% move speed), `Plated Vest` (+50 Max HP), `Magnet Coil` (2x loot pickup radius).
* **Regional Link Towers:** Walking up to a Link Tower activates it permanently, expanding MinimapRadar range and awarding `+2 Scrap Grenades` and `+6 Scrap Metal`.
* **Regional Bosses:** Each region guards its transport hub or rare tech with a scaled Boss unit (`Heavy Tram Warden`, `Drydock Sentinel`, `Reactor Core Guardian`) tracked by a bottom-center Boss HP Bar, enraging (`+25%` speed) below `50%` HP, and dropping an `Overcharge` core (`2x` attack speed & damage + golden tool glow for `8s`).
* **3-Hit Melee Combo, Swing Arcs & Target Inspector:** Every 3rd consecutive swing lands a `1.5x` critical hit (`CRIT!` 3D text) with a `1.8s` combo decay timer, tool-tier-tinted 3D swing arc VFX, and contact spark VFX. Damaged props tilt below `50%` HP and block incoming `EnemyBolt` projectiles as cover. A bottom-center Target Inspector pill displays the locked target's name, hardness tier, and HP.
* **Explosive Red Barrels & Supply Crates:** Volatile barrels detonate in a `4.8m` AoE (`120` damage) when broken, chaining into nearby breakables and enemies. Marked supply crates drop medkits (`+35 HP`) on break.
* **Combat Feedback & Smelting:** Player hits trigger a `ScavengerVisual` hit-flash, heavy boss-scaled camera shake, and a HUD red `DamageFlash` vignette (`<25%` HP tints `HPBar` crimson with a warning banner); enemies flash on hit and pulse their telegraph warning ring before striking, and bosses display a glowing gold/crimson ground aura ring. Breakable world HP bars are color-coded green (breakable) vs crimson (tool tier too low). The Workbench includes a `4 Wood -> 2 Scrap Metal` smelter, `3 Wood, 2 Metal -> +45 HP` Field Patch, and next-tool damage preview (`DMG X -> Y`).
* **Unique Materials & Proportional Scale:** Distinct destructibles yield unique materials (`rubber_scrap` from tires, `brick_fragment` from chimneys, `electronic_board` from trucks, `alloy_shard` from tanks/reactors), with vehicles, depots, towers, and obstacles scaled proportionally to the `1.8m` scavenger.
* **Stamina & Permanent Stat Cooking:** `PlayerController` tracks `Stamina` (`StaminaBar` in `TopBar`, `28` cost per dodge, `8` per melee swing, `24/s` regen). The Workbench supports permanent stat cooking/crafting (`Iron Ration` `+15 Max HP`, `Stamina Brew` `+20 Stamina`, `Scrap Whetstone` `+10% DMG`) persisted in `SaveSystem` JSON v5.
* **Fog of War, Hidden POIs & Mastery:** `MinimapRadar` tracks explored `6m` cells (`SaveSystem.explored_cells`), shrouding unexplored sectors until walked or scanned by an active `LinkTower`, revealing pulsing `PointOfInterest` caches. Dismantling `100%` of a region's breakables grants a permanent `+10%` Mastery Damage bonus. Regrowing `ScrapPile` nodes prevent material soft-locks, Link Towers spawn a `Relay Guard` on activation, and Regions 2–3 feature ranged `EnemyBolt` drones and `Exploder` AoE drones.
* **Mobile Lifecycle, Settings & Haptics:** `HUD` adapts `SafeMargin` to `DisplayServer.get_display_safe_area()`, `project.godot` enables `window/energy_saving/keep_screen_on`, auto-saves and pauses on `NOTIFICATION_APPLICATION_PAUSED` / `NOTIFICATION_APPLICATION_FOCUS_OUT`, and handles Android Back (`NOTIFICATION_WM_GO_BACK_REQUEST`). Pause Menu persists Audio Mute, Haptics (`Input.vibrate_handheld`), and Camera Shake preferences (`SaveSystem` JSON v6), while `ToolLabel` surfaces `[UPGRADE READY]` when crafting materials suffice.
* **3D World Craft, Campfires & Enemy Silhouettes:** Access roads render dashed lane stripes, `PointOfInterest` caches use armored lockboxes + antenna beacons, every Workbench features a 3D glowing `Campfire`, perimeter yards include concrete Jersey barriers, boulders, Crater crystal clusters, and sub-zone sector signs, non-boss drones experience `0.14s` melee hit-stagger, and enemies carry distinct 3D silhouettes (`is_boss` pauldrons, `is_ranged` stabilizer wings, `is_exploder` glowing hazard tanks).
* **Mobile Workbench Grid & Popups:** `CraftingPrompt` organizes secondary crafting/cooking/smelting/refining actions into a compact 2-column `ActionGrid` (including high-tier Scrap Refinery synthesis: `10 Metal -> 1 Titanium Plate`, `8 Wire -> 1 Superconductor`), and both Workbench and Transport popups support explicit `Close` buttons alongside walking out of range.
* **Waypoints, Radar Zoom, Audio & Stats:** `MinimapRadar` supports tap-to-zoom (`2.6x` / `1.6x`), highlights renewable scrap piles with distinct bright green diamonds, and displays a perimeter directional arrow toward the active regional objective (`LinkTower` or `TransportHub`). The Expedition Menu provides an `Audio: ON/MUTED` toggle and tracks `Objects Dismantled`, `Enemies Defeated`, and `Bosses: X/3` in `SaveSystem` JSON v7.
* **Dynamic Polish, Sound & Endgame Mutator (v1.3.0):** Player walk cycles trigger procedural subtle footsteps audio, vacuumed loot pickups emit a trailing CPUParticles3D trail, idle enemies patrol in subtle wander arcs, boss encounters trigger a dynamic rhythmic industrial percussion heartbeat, and post-orbital extraction unlocks an optional `Hazard Protocol` mutator toggle (+50% scrap drops, 1.5x enemy damage, +25% player speed, and `[HAZARD]` top-bar cue).
* **3D Props, Boss Finish & Tripmine HUD (v1.4.0):** Integration of 4 CC0 3D models (`dumpster`, `barrier_hazard`, `cone_hazard`, `engine_block`) across all 3 regions, boss defeat slow-motion cinematic finish (`Engine.time_scale = 0.25` for 0.35s) with guaranteed Overcharge Core drop, and an anchored bottom-right Combat HUD `MineButton` with dynamic inventory count.
* **Combat Juice, Rare Beams & Radar Alerts (v1.5.0):** 3-hit melee combo finisher unleashes a 2.8m unshaded expanding radial shockwave disc that staggers non-target enemies and breaks fragile props; rare materials (`induction_motor`, `titanium_plate`, `superconductor`, `fusion_cell`) and Overcharge cores project vertical 2.8m unshaded beacon light pillars; hostile enemies in CHASE/ATTACK states pulse urgently on `MinimapRadar` between danger red and white; under-geared prop strikes emit high-velocity deflection spark bursts with randomized metallic audio.
* **Active Magnet Pulse, Streaks & Alert Pops (v1.6.0):** Active Electromagnetic Pulse (`pulse_magnet()`) via HUD `MagButton` vacuums all loose salvage within 18m instantly with an expanding unshaded teal wave; hostile transitions pop an unshaded `!` billboard over enemy units with alert audio; destruction streaks chain actions within 2.4s awarding `x2`, `x3`, `x4` salvage bonuses and banner cues.
* **Physical Tumbling Debris & 2D-to-3D Pipeline (v1.7.0):** Lethal prop dismantles and volatile barrel detonations spawn physically simulated tumbling fragments (`DebrisChunk.gd`) with material-specific geometries (long wood splinters, flat metal shards, blocky stone rubble, glowing tech crystals), initial directional impulses, tumbling angular velocity, gravity, ground restitution bounce (`y = 0.06`), alpha fading, and strict budget pooling (`MAX_ACTIVE_CHUNKS = 24`). Integrated user-guided 4-step 2D-to-3D asset pipeline into `ART_BIBLE.md`.
* **4-Region Roster, Multi-Phase Regional Bosses & Interior Bunker Sub-Zones (v3.7.0):** Expands the world to four regions (`Rust Basin`, `Santa Monica Coast`, `Crater Colony`, and `Chicago`) with Orbital Extraction staged in Chicago, SaveSystem JSON v9 (3 slots with full secondary-system reset including `ToolSystem`), 5 distinct telegraphed multi-phase bosses (`Heavy Tram Warden`, `Drydock Sentinel`, `Reactor Core Guardian`, `Bean Warden`, `Skyway Warden`) with delayed strike windows and recurring phase specials, live `is_exploder` detonation, and enclosed interior bunker sub-zones routed through `WorldHopManager.enter_subzone()` / `exit_subzone()` with isolated `sub_<id>_<cx>_<cz>` destruction bitsets.

---

## 7. Rendering Pipeline & Audio
* **Renderer:** Godot 4 Compatibility Renderer (OpenGL ES 3.0) with velocity-based camera look-ahead.
* **Lighting & Atmosphere:** Single `DirectionalLight3D` with region-specific `WorldEnvironment` `ProceduralSkyMaterial` and fog presets per region. Zero point-light shadows on mobile.
* **Shaders, Pooling & VFX:** Procedural ground tile shader (`ground_grid.gdshader`), animated ocean shimmer (`water_shimmer.gdshader`), pooled `DebrisBurst`, `DebrisChunk`, & `FloatingText` VFX (flushed via `clear_pool()` and `clear_all()` on region hops), `HopFade` transition curtain, and lightweight `CPUParticles3D` regional atmosphere.
* **Audio:** Procedural 8-SFX WAV bank (`AudioManager` pooled playback with pitch-layered `play_cue()` triggers for `laser`, `enrage`, `cook`, `poi`, `footstep`, and `refine`, dynamic boss combat rhythm percussion, plus Master bus mute persistence).
