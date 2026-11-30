# Dismantle World

[![CI](https://github.com/merlo45/dismantle-world/actions/workflows/ci.yml/badge.svg)](https://github.com/merlo45/dismantle-world/actions/workflows/ci.yml)
![Platform](https://img.shields.io/badge/Platform-Android%20ARM64-green.svg)
![Engine](https://img.shields.io/badge/Engine-Godot%204.3%2B%20%7C%20Compatibility%20GLES3-blue.svg)
![Tests](https://img.shields.io/badge/Tests-226%2B%20Passing-brightgreen.svg)

**Dismantle World** is a fast-paced 3D open-world dismantle action RPG developed in Godot 4 for Android. Players explore fragmented regions, smash environmental structures for raw materials, craft higher-tier tools, and repair broken transport links to access new zones.

---

## Key Gameplay Features

* **3D Open-World Destruction:** Smash hundreds of environmental structures ranging from wooden pallets, dumpsters, and chain-link fences to industrial engine blocks, cars, blast doors, and reactor cores.
* **6-Tier Hardness System:** Breakables enforce strict material hardness tiers (1: Fragile, 2: Soft Metal, 3: Heavy Wood & Stone, 4: Structural Steel, 5: Reinforced Composite, 6: Exotic Alloys). Under-geared strikes deflect with zero damage, audio clangs, and spark particles.
* **World-Hopping Regional Progression:** Travel between three expansive, handcrafted regions:
  1. **Rust Basin:** Classic retro-industrial zone (train depots, scrap yards, Armored Tram transport hub).
  2. **Drowned Sector:** Flooded sci-fi ruins (submerged structures, cargo cranes, Sealed Submersible transport hub).
  3. **Crater Colony:** Derelict exo-habitat (geodesic domes, rover yards, Orbital Shuttle extraction hub).
* **Deep Combat Mechanics:**
  - 3-hit melee combos with tool-tier tinted swing arcs, contact sparks, and 3rd-hit critical strikes (`CRIT!`).
  - Active dodge roll with invulnerability frames (i-frames) and stamina management.
  - Throwable Scrap Grenades (AoE blast with +1 effective hardness tier) and deployable Scrap Tripmines with dynamic HUD counters.
  - Enemy AI with Patrol wandering, Alert, Chase, and Attack states, hit-stagger, and ranged laser/drone variants.
  - Roaming Regional Bosses (`Heavy Tram Warden`, `Drydock Sentinel`, `Reactor Core Guardian`) with telegraph warning circles, enrage phases (<50% HP), slow-motion death finishes, and guaranteed Overcharge Core drops.
* **Persistent Destruction Bitsets:** Broken objects stay destroyed permanently with minimal memory overhead using per-chunk bitfield save states (<80 KB for 20,000 objects).
* **Multi-Slot Save Profiles:** 3 independent save slots with play-time tracking, dismantled object counters, boss defeat badges, and settings persistence.
* **Mobile-Optimized HUD & Touch Controls:**
  - Dynamic virtual analog stick for 360° motion.
  - Swipe camera orbit and responsive zoom controls.
  - Minimap radar with dynamic scan radius, fog of war, objective waypoints, regrowing scrap pile indicators, and hostile aggro warning pulses.
  - Safe-area inset adaptation for Android display cutouts and punch-hole cameras.

---

## Technical Specifications

| Parameter | Specification |
|---|---|
| **Target Engine** | Godot Engine 4.3+ (Headless verified on Godot 4.7) |
| **Renderer** | Mobile Compatibility Renderer (OpenGL ES 3.0) |
| **Platform** | Android ARM64 (Android 8.0+ / API 26+) |
| **Target Frame Rate**| 60 FPS capped on physical mobile hardware |
| **Lighting** | Single DirectionalLight3D + procedural sky; zero dynamic point-light shadows |
| **World Streaming**| 64m coordinate sectors with 3x3 active neighbor ring |
| **Verification Suite**| Over 212 headless integration & unit tests running in CI |

---

## Documentation Directory

* [Game Design Document (GDD)](docs/GDD.md) — Complete game design, material tables, combat formulas, and regional milestones.
* [Build & Deployment Architecture](docs/BUILD_SYSTEM.md) — Multi-node build pipeline, Termux development, VPS compilation, and ADB deployment.
* [Development Roadmap](docs/ROADMAP.md) — 150+ iterative milestones detailing implementation history and upcoming phases.
* [Art Bible & Technical Budgets](docs/ART_BIBLE.md) — Visual standards, color palette tokens, triangle budgets, and shader guidelines.
* [Continuous Verification Loop](docs/VERIFICATION_LOOP.md) — Automated testing philosophy, headless runner scripts, and verification gates.
* [Anti-Slop Standards](docs/ANTI-SLOP.md) — Design principles ensuring purposeful, handcrafted UX and mechanics.

---

## Building and Verification

### Running Headless Tests Locally
```bash
godot --headless --path . -s tests/gameplay_verification.gd
```

### Exporting Android APK
```bash
mkdir -p build
godot --headless --path . --export-debug "Android" build/dismantle_world.apk
```

For full details on remote VPS compilation and wireless ADB deployment, see [BUILD_SYSTEM.md](docs/BUILD_SYSTEM.md).
