# Dismantle World

3D open-world dismantle action RPG developed in Godot 4 for Android.

Players explore fragmented regions, smash environmental structures for raw materials, craft higher-tier tools, and repair broken transport links to access new zones.

---

## Features

* **3D Open World Destruction:** Smash objects ranging from wooden pallets and chain-link fences to cars, blast doors, and industrial structures.
* **World-Hopping Progression:** Travel between the three major regions—Rust Basin (Retro-Industrial), Drowned Sector (Flooded Sci-Fi), and Crater Colony (Exo-Habitat)—requires completing regional milestones and rebuilding transport machinery (armored tram, cargo submersible, orbital shuttle).
* **Hardness vs. Tool Tiers:** Objects require matching or higher weapon hardness to damage; under-geared strikes deflect with 0 damage.
* **Persistent Destruction Bitsets:** Broken objects stay destroyed permanently with minimal memory overhead using per-chunk bitfield save states.
* **Android Performance Targets:** Built on Godot 4 Compatibility Renderer (OpenGL ES 3.0), low-poly atlas texturing, and 64m chunk streaming to run reliably within mobile memory budgets.

---

## Documentation

* [Game Design Document](docs/GDD.md)
* [Art Bible & Technical Budgets](docs/ART_BIBLE.md)
* [10-Iteration Roadmap](docs/ROADMAP.md)
* [Continuous Verification Loop](docs/VERIFICATION_LOOP.md)
* [Anti-Slop Reference Standards](docs/ANTI-SLOP.md)

---

## Development Setup

* Engine: Godot 4.3+ (Compatibility Renderer)
* Platform: Android (ARM64)
