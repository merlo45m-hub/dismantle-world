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

## 5. Mobile Touch Controls

* **Left Screen Area:** Floating virtual analog stick (8-way movement).
* **Right Screen Area:**
  * **Primary Strike Button:** Tap to swing equipped dismantle tool once; hold to continuously attack the nearest locked target.
  * **Dodge / Sprint Button:** Quick tap initiates roll (invulnerability frames: 0.25s); hold triggers sprint.
  * **Tool Swap Carousel:** Fast thumb swipe switches between primary melee tool, secondary cutting tool, and throwable/explosive.
* **Auto-Magnetic Pickup:** Materials dropped on destruction gravitate toward the player within a 3.5m radius.

---

## 6. Rendering Pipeline
* **Renderer:** Godot 4 Compatibility Renderer (OpenGL ES 3.0).
* **Lighting:** DirectionalLight3D with simple baked shadows or orthographic depth shadows. No real-time omni-light shadows on mobile.
* **Meshes:** Low-poly models sharing 2-3 master texture palettes (atlas textures) to minimize GPU draw calls.
* **Debris:** GPU particles with fixed lifetime (1.2s max), no CPU RigidBody physics for rubble debris.
