# Custom 3D Assets

All hand-built or procedurally generated models for Dismantle World live here. Third-party/CC0 imports stay in `../props/`.

## Rules
- Every custom model is a `.glb` (glTF 2.0) under 1200 triangles, run through `tools/blender_retopo.py`.
- Every model has a generator script in `tools/` so it can be rebuilt (currently `tools/generate_coastal_props.py`).
- Register new models in `RegionBuilder.MODELS` with a `res://assets/models/custom/` path.
- Match the look in `assets/reference/` before exporting.

## Style (from `assets/reference/santa_monica/`)
- Illustrated, hard dark outlines, flat colour blocks with one warm rim light.
- Beach houses: stacked boxes, pitched gray roofs, purple/pink/yellow/charcoal siding, garage doors at street level.
- Road: dark asphalt, white dashed lane lines, yellow double centre line, concrete sea wall, storm grates.
- Beach: warm sand, striped umbrellas, surfboards stuck upright, towels, wide teal surf.
- Skyline: Ferris wheel and pier at sunset.

## Assets
| File | Generator | Tris |
|---|---|---|
| `palm_tree.glb` | `tools/generate_coastal_props.py` | 158 |
| `lifeguard_tower.glb` | `tools/generate_coastal_props.py` | 86 |
| `beach_house_pink.glb` | `tools/generate_coastal_buildings.py` | 126 |
| `beach_house_yellow.glb` | `tools/generate_coastal_buildings.py` | 90 |
| `beach_house_dark.glb` | `tools/generate_coastal_buildings.py` | 126 |
| `ferris_wheel.glb` | `tools/generate_coastal_buildings.py` | 316 |
