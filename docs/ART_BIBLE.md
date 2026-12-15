# Dismantle World — Art Bible & Technical Specification

## 1. Art Direction & Philosophy
* **Aesthetic:** Stylized low-poly post-collapse. Clear silhouettes, readable geometry, saturated focal accents against muted environmental tones.
* **Camera Perspective:** Fixed 55-degree isometric top-down camera with subtle orthographic-style framing. Every prop must read clearly from high angles.
* **Core Rule:** Form follows destruction. Objects with higher hardness tiers feature heavier visual geometry (thick steel flanges, reinforced rivets, dense concrete footings) to communicate resistance before the player strikes.

---

## 2. Regional Visual Palettes

### Region 1: Rust Basin (Retro-Industrial)
* **Theme:** Abandoned rail spurs, rusted fabrication sheds, brutalist concrete yards.
* **Color Palette:**
  * Dominant: Weathered Iron (`#3A3D40`), Raw Concrete (`#6B7275`).
  * Secondary: Rust Orange (`#B85D19`), Corrugated Tin (`#8E979D`).
  * Accent / Interactive: Industrial Safety Yellow (`#E5A912`), Hydraulic Blue (`#2A6F97`).

### Region 2: Drowned Sector (Flooded Sci-Fi Ruins)
* **Theme:** Sunken corporate towers, rusted crane docks, flooded laboratory barges.
* **Color Palette:**
  * Dominant: Deep Ocean Navy (`#102236`), Murky Water Teal (`#1C4E5B`).
  * Secondary: Oxidized Copper (`#3D8B7A`), Wet Asphalt (`#23282E`).
  * Accent / Interactive: High-Visibility Emergency Orange (`#FF5E13`), Neon Buoy Green (`#39E58C`).

### Region 3: Crater Colony (Derelict Exo-Habitat)
* **Theme:** Shattered geodesic biospheres, automated rover depots, cold lunar dust.
* **Color Palette:**
  * Dominant: Regolith Ash (`#25282A`), Ceramic White (`#DCE1E3`).
  * Secondary: Titanium Slate (`#4A525A`), Carbon Fiber Black (`#121416`).
  * Accent / Interactive: Warning Violet (`#8B3AE2`), Reactor Plasma Cyan (`#00D9E1`).

---

## 3. Technical Constraints & Mesh Budgets (Android Target)

Android thermal and memory ceilings require strict limits on geometry, materials, and draw calls.

| Asset Type | Maximum Triangles | Texture Allocation | Collision Primitive |
|---|---|---|---|
| Small Prop (Crate, tool, debris) | 80 – 350 tris | Shared 256x256 Palette | BoxShape3D / SphereShape3D |
| Medium Prop (Fence, tank, workbench) | 350 – 1,100 tris | Shared 256x256 Palette | ConvexPolygonShape3D or Compound Box |
| Vehicle / Machine (Tram, car, sub) | 1,100 – 2,800 tris | 512x512 Regional Atlas | Compound Primitive Collision |
| Player Character | 1,200 – 2,200 tris | 512x512 Character Atlas | CapsuleShape3D (radius=0.4m, height=1.8m) |
| Standard Enemy | 900 – 2,200 tris | Shared 256x256 Palette | CapsuleShape3D / CharacterBody3D |
| Elite / Gatekeeper | 2,600 – 4,500 tris | Two Palettes Allowed | Compound Primitive Collision |
| Boss | 5,000 – 8,000 tris | 512x512 Atlas | Compound Primitive Collision, LOD required |
| Active Screen Budget | < 45,000 tris total | Maximum 6 Material Draw Calls | Simple StaticBody3D / CharacterBody3D |

Enemy classes were added after measuring a reference build: enemies there sit at 3,403 tris median, above this table's old 2,800 vehicle ceiling. Derivation and the balance bands that go with it: [ASSET_AND_BALANCE_SPEC.md](ASSET_AND_BALANCE_SPEC.md).

---

## 4. Texturing & Material Pipeline
* **Palette UV Mapping:** Meshes use untextured low-poly color palettes rather than bespoke UV wraps. Each face collapses into a single pixel coordinate on a 256x256 color palette PNG.
* **Shader Rules:**
  * Engine Renderer: Godot 4 Compatibility (OpenGL ES 3.0).
  * Material Type: StandardMaterial3D with `roughness = 0.75`, `metallic = 0.1` (or `0.8` for metals).
  * No normal maps, height maps, or subsurface scattering on mobile runtime props.
  * Shared materials across props allow Godot's batching system to draw multiple meshes in a single GPU call.

---

## 5. Lighting & Environmental Shading
* **Sunlight:** Single `DirectionalLight3D` angled at 45 degrees pitch, 35 degrees yaw.
* **Shadows:** Orthographic directional shadow map with 1024x1024 resolution and tight camera frustum fit.
* **Ambient Lighting:** Procedural background clear color with soft sky contribution (`Color(0.12, 0.14, 0.18)`). Point lights and spot lights cast **zero dynamic shadows** to protect mobile fill rate.

---

## 6. Destruction Feedback & Visual Cues
1. **Anticipation (Hover/Aim):** Nearest breakable within player swing arc displays a subtle high-contrast outline or ground cursor.
2. **Impact Shake:** Target node executes a 0.08s positional jitter Tween upon taking damage.
3. **Deflection Ping:** Striking an object with insufficient hardness triggers a high-frequency spark burst (6 particles, 0.25s lifetime) and an on-screen warning banner.
4. **Breakdown Particle Pop:** On zero health, spawn 8-12 low-poly debris chunks that pop upward with slight radial velocity, fall under gravity, and fade out at 1.0s.
5. **Drop Collection:** Smashed loot spawns with 0.4s floating hover, then lerps along a bezier arc toward the player when within the 3.5m magnetic radius.

---

## 7. 2D-to-3D glTF Asset Pipeline & Modeling Workflow

To convert 2D reference images and concept layouts into optimized 3D assets for Godot:

1. **Geometry Blockout:**
   - Block out simple low-poly geometric primitives in Blender (or procedural CSG meshes) to match the scene layout and scale proportions (1.8m scavenger reference).
2. **Texture Projection & UV Alignment:**
   - Project 2D reference textures or color atlas palettes onto the geometry.
   - Align UV maps to single-pixel color coordinates on the shared 256x256 palette PNG to eliminate per-object texture overhead.
3. **glTF / GLB Seamless Export:**
   - Export models as standardized `.glb` (glTF 2.0 Binary) containing vertex positions, normals, UVs, and material assignments for seamless one-step import into Godot 4.
4. **Edge Loop Optimization & Mobile Performance:**
   - Manually optimize edge loops to remove redundant coplanar vertices.
   - Maintain strict triangle budgets (small props <350 tris, vehicles/machines <2,800 tris).
   - Ensure clean topology for animated pivots (swing arcs, doors, hatches) and zero T-junction artifacts.

### 7.1 Automated Retopology, Edge Flow & Mesh Health Standards

To maintain peak 60 FPS performance on mobile GLES3 while supporting smooth mechanical and skeletal deformations:

* **Automated Modifier Pipeline:**
  - **Decimate Modifier (Planar Mode):** Applied at 2.5° to 5.0° angle limits to collapse redundant coplanar polygon clusters on flat architectural walls, road slabs, and vehicle panels without compromising silhouette boundaries.
  - **Decimate Modifier (Collapse Mode):** Applied to curved mechanical surfaces with symmetry preserved across primary axes to reach target triangle budgets.
  - **Remesh Modifier (Voxel & QuadriFlow):** Utilized for high-density concept sculpts or organic forms to rebuild clean, quad-dominant base topology prior to low-poly simplification.
* **Mesh Health Diagnostics & Non-Manifold Triage:**
  - **Non-Manifold Geometry Elimination:** Analyze and resolve non-manifold edges, boundary loops, interior hidden faces, and non-contiguous normals (`bmesh.ops.select_non_manifold`).
  - **Zero-Area & Degenerate Faces:** Purge zero-area triangles, colinear slivers, and duplicate vertices via weld / remove doubles within `0.0005m` epsilon.
  - **Polygon Density Distribution:** Rebalance polygon density so geometric detail concentrates strictly along visual silhouettes, chamfered impact edges, and interactive dismantle seams rather than flat occluded surfaces.
* **Deformation Joint Edge Flow:**
  - **Joint Loop Reinforcement:** Models with moving parts (vehicle doors, opening engine hoods, robotic joints, weapon hinges) require a minimum of 3 concentric or parallel edge loops spanning the bend axis to prevent polygon pinching and shading inversion.
  - **Contour Edge Flow:** Orient edge rings to follow natural mechanical contours and surface stress lines, maximizing vertex post-transform FIFO cache efficiency on mobile GPUs.

---

## 8. Automated Asset Ingestion & Library Pipeline
* **Source Repositories:** CC0 libraries (Kenney, Polygonal Mind / os3a, Quaternius).
* **Automated Processing:**
  1. Retrieve raw GLB/FBX via Asset Grabber MCP.
  2. Run headless Blender retopology script (`tools/blender_retopo.py`) with Decimate, non-manifold repair, and normal validation.
  3. Re-map UV islands to project color palette.
  4. Export optimized GLB into `assets/models/props/`.
  5. Assign `BreakableObject` metadata and collision shapes in Godot.

---

## 9. Coastal Highway / Santa Monica Style Reference & Asset Spec

Based on recent Gemini visual concepts (coastal highway, beachfront architecture, and scavenger dismantle layouts):

* **Architectural Language:**
  - **Modern Beachfront Residences:** Multi-story cubist and box-framed residences with flat roof decks, tinted balcony glass, and recessed ground-floor vehicle garages.
  - **Pastel Beachfront Townhouses:** Narrow-lot Victorian and Craftsman beachfront homes in high-contrast pastel palettes (lavender, soft rose, warm cream) with steep gables, dormers, and roll-up garage doors.
  - **Coastal Highway Infrastructure:** Multi-lane asphalt expressway running parallel to the shoreline, marked by painted white dash lines, concrete crash barriers, elevated curb drainage grates, and roadside streetlamps.
* **Beachfront & Marine Scenery:**
  - **Amusement Pier Landmark:** Distant illuminated wooden pier extending into the ocean with lit Ferris wheel, coaster framing, and timber support pilings.
  - **Ocean Shading & Shoreline:** Dynamic wave crest foam along the tide line, transitioning from turquoise surf to deep indigo water using the project's mobile water shader.
* **Interactive Dismantle Candidates:**
  - `surfboard`: Lightweight composite fiberglass / foam core (Hardness Tier 1, drops `scrap_plastic`, `scrap_resin`).
  - `beach_umbrella_lounger`: Aluminum tubing with canvas shading (Hardness Tier 1, drops `scrap_cloth`, `soft_metal`).
  - `coastal_sedan_coupe`: Parked coastal vehicles with opening hatches and removable wheels (Hardness Tier 4, drops `scrap_metal`, `rubber_scrap`, `engine_block`).
  - `highway_drainage_grate`: Heavy cast iron drainage barrier (Hardness Tier 3, drops `scrap_iron`, `stone_chunk`).
  - `pier_timber_piling`: Salt-treated structural heavy timber (Hardness Tier 3, drops `scrap_wood`, `industrial_nails`).

---

## 10. Chicago Millennium Park / Blue Hour Reference & Asset Spec

Based on TikTok live stream captures (@brianreally) of Millennium Park at blue hour (2026-11-30 17:50-17:54), featuring Cloud Gate (The Bean), Willis Tower, and Chicago Loop skyline:

* **Architectural Language:**
  - **Cloud Gate (The Bean):** Polished stainless steel ovoid, mirror-like reflections of deep indigo sky and warm building lights, concave underside glowing warm gold (~2.8m arch), visitors walking through arch provide scale.
  - **Willis Tower (Sears Tower):** Bundled tube design, dark glass facade, **twin broadcast antennas** (key identifier), vertical emphasis with setbacks.
  - **Trump Tower:** Tall dark blue glass, flat roof, uniform window grid, mechanical penthouse.
  - **Aon Center:** Rectangular glass-steel, uniform window grid, red aircraft warning lights on corners.
  - **Carbide & Carbon Building:** Art Deco, warm stone/brick facade, **stepped decorative crown** with gold edge lighting, geometric setbacks.
  - **Crain Communications Building:** Distinctive **slanted/angled roof** (diamond-shaped), blue accent lighting along roof edges.
  - **Smurfit-Stone Building:** Angular pointed crown, warm white edge lighting, geometric setbacks to spire tip.
  - **St. Regis Chicago:** Three interconnected angular towers, sleek all-glass, scattered lit windows.
  - **875 N Michigan (John Hancock Center):** X-bracing structural expression, dark glass, twin illuminated top windows, twin antennas.

* **Blue Hour Lighting & Atmosphere:**
  - **Sky:** Deep indigo `#0A1A3A` → Royal blue `#14346A` gradient.
  - **Warm building lights:** Amber `#E8A838`, Window yellow `#F5E07A`, Warm white `#FAEB8C`.
  - **Cool accent lighting:** Blue `#1A5A8A`, Steel blue `#3A5A7A`, Crain blue `#1A5A8A`.
  - **Autumn foliage:** Burnt orange `#C45A1A`, Crimson `#A02A1A`, Gold `#D4A02A`.
  - **Concrete/stone:** Plaza grey `#6A7078`, Building dark `#2A2E2E`.
  - **Bean reflections:** Mirror of sky + warm lights (environment mapping).

* **Interactive Dismantle Candidates (Chicago Landmarks):**
  - `cloud_gate` (The Bean): Polished stainless steel (Tier 6 Exotic Alloys, drops `superconductor`, `fusion_cell`).
  - `willis_tower`: Dark glass + twin antennas (Tier 6 Exotic Alloys, drops `superconductor`, `fusion_cell`).
  - `trump_tower`: Dark blue glass, flat roof (Tier 5 Reinforced Composite, drops `titanium_plate`, `ceramic_turbine`).
  - `aon_center`: Glass-steel, red aircraft lights (Tier 4 Structural Steel, drops `high_tensile_steel`, `copper_wire`).
  - `carbide_carbon`: Warm stone, stepped gold crown (Tier 5 Reinforced Composite, drops `titanium_plate`, `ceramic_turbine`).
  - `crain_communications`: Slanted roof, blue accent (Tier 4 Structural Steel, drops `high_tensile_steel`, `rubber_scrap`).
  - `smurfit_stone`: Angular crown, gold edge lighting (Tier 4 Structural Steel, drops `high_tensile_steel`, `industrial_nails`).
  - `st_regis`: Angular all-glass, scattered lit windows (Tier 5 Reinforced Composite, drops `titanium_plate`, `superconductor`).
  - `john_hancock`: X-bracing, twin top windows (Tier 5 Reinforced Composite, drops `titanium_plate`, `hydraulic_pump`).
