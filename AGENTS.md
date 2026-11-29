# AGENTS.md — Dismantle World

## Immutable References
Read these before editing code or adding content:
- `docs/GDD.md` — Gameplay mechanics, hardness tiers, world-hopping progression.
- `docs/ART_BIBLE.md` — Mobile polycount budgets, regional palettes, GLES3 material rules.
- `docs/ANTI-SLOP.md` — Writing and UI copy standards.
- `docs/VERIFICATION_LOOP.md` — Mandatory 4-stage closed verification loop.

## Mandatory Closed Feedback Loop
Never report a change complete until all applicable gates pass with exit code 0:
1. Headless parse check: `godot --headless --path . --check-only --quit`
2. Headless gameplay suite: `godot --headless --path . --script res://tests/gameplay_verification.gd`
3. GitHub Actions CI green on `main` (`.github/workflows/ci.yml`)
4. On Android deploy: verify live `pidof com.merlo45.dismantleworld` and zero `godot:E` errors in `adb logcat`.

## Engine & Architecture Rules
- Engine: Godot 4 (Compatibility Renderer / OpenGL ES 3.0) targeting Android ARM64.
- Keep `SaveSystem` chunk destruction bitsets region-scoped (`region_chunkX_chunkZ`).
- Never use `change_scene_to_file()` for regional travel — always route through `WorldHopManager.request_hop()`.
- Never add CPU `RigidBody3D` debris for smashed props — use `DebrisBurst` or GPU particles.
- One tested feature per commit using Conventional Commits (`feat:`, `fix:`, `docs:`, `ci:`, `test:`).
