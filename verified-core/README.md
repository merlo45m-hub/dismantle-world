# Verified Core (`agy` + Lean 4 + `con-leche`)

Scoped formal verification for pure, discrete Dismantle World state transitions and economy math.

## Scope Rules
- **Use here:** Pure economy, crafting, inventory conservation, tool-tier pierce formulas, and clamping invariants.
- **Do not use here:** Godot UI, shaders, 3D world layout, animations, audio, or physics. Keep those in `gameplay_verification.gd`.
- **Zero Mathlib:** Rely strictly on Lean `Init` (`omega`, `simp`, `cases`, `split`) so builds stay small and fast.

## Execution Architecture
- **Phone (`agy`):** Edits `Solution.lean` / GDScript and pushes to GitHub.
- **GitHub Actions (`.github/workflows/verified-core.yml`):** Path-filtered CI runs Lean `v4.36.0`, checks `Challenge` vs `Solution` via `con-leche --olean --compare --jobs=2`, and asserts `lake exe emit-vectors` matches `verified-core/vectors.json` bit-for-bit.
- **Why CI instead of VPS:** Keeps the 6 GB VPS (running 43 active Docker containers with limited free disk/swap) clean and enforces a tamper-proof `Challenge.lean` boundary in git/CI.
- **Closing the porting gap:** `tests/gameplay_verification.gd` loads `res://verified-core/vectors.json` and verifies live GDScript (`BoltProjectile`, `CraftingSystem`, `InventoryManager`, `PlayerController`) matches the proven Lean outputs.
