# Asset and Balance Targets

Design targets for Dismantle World, derived from a measured reference build
(DYSMANTLE, 10tons engine) and mapped onto the budgets already in
`ART_BIBLE.md` and `GDD.md`.

These are aggregates — medians, percentiles and proposed bands — not a copy of
the reference content. Its art, level data and specific stat rows stay out of
this project; what is borrowed here is scale information: how heavy a prop of a
given class usually is, how much health survives a hit, how much a tier costs.

Raw figures sit in `spec_targets.json`. Method and source data:
`/root/dismode` (scripts, tables, mesh index) on the VPS.

---

## 1. What the reference measures

1,547 meshes, 1,529 actor stat blocks, 372 recipes, 160 item modifiers.

| Class in reference | models | tris p50 | tris p75 | tris max |
|---|---|---|---|---|
| world tiles / ground pieces | 555 | 138 | 496 | 3,486 |
| buildables (walls, doors) | 25 | 84 | 145 | 310 |
| props / objects | 665 | 416 | 1,048 | 44,536 |
| interactives (benches, machines) | 82 | 850 | 1,900 | 17,735 |
| tools and held items | 34 | 345 | 884 | 3,456 |
| headgear | 16 | 666 | 898 | 1,338 |
| enemies | 68 | 3,403 | 5,368 | 13,213 |
| player characters | 9 | 2,632 | 3,294 | 4,852 |
| creatures / animals | 10 | 1,145 | 2,080 | 3,624 |

Materials: median 1 texture per model, p90 3, max 6 surfaces. That maps to
palette slots in our pipeline — one palette for almost everything, three for
multi-part machines.

---

## 2. Mesh budget decision

Our current `ART_BIBLE.md` table holds up against this data, with one change.

| Our class | Current budget | Reference p50 / p75 | Verdict |
|---|---|---|---|
| Small prop | 80–350 | tiles 138 / 496 | keep |
| Medium prop | 350–1,100 | props 416 / 1,048 | keep |
| Vehicle / machine | 1,100–2,800 | interactives 850 / 1,900 | keep |
| Player character | 1,200–2,200 | 2,632 / 3,294 | keep, ours is leaner on purpose |

**Change:** enemies have no row today and inherit the vehicle ceiling of 2,800,
while the reference sits at 3,403 median. Add a separate class:

| New class | Budget | Notes |
|---|---|---|
| Standard enemy | 900–2,200 | one palette, one material, no LOD |
| Elite / gatekeeper | 2,600–4,500 | two palettes allowed, LOD at 18 m |
| Boss | 5,000–8,000 | LOD required, single instance on screen |

Rationale: gatekeeper fights are the pacing walls in `GDD.md` §2. A 2,800-tri
ceiling forces silhouette compromise exactly where the player looks longest.

**Screen budget check:** 60 props at 400 tris (24,000) + 8 standard enemies at
1,600 (12,800) + player 2,000 + effects 4,000 = 42,800, inside the current
45,000 ceiling. Keep 45,000 and instrument it — a per-frame triangle counter in
the debug overlay, asserted in the headless perf test.

---

## 3. Destruction targets

The reference gates destruction with a per-actor minimum damage threshold, not
only hit points. Weak hits do nothing at all. That single field is what makes a
crowbar feel useless on concrete and a sledge feel different, and our ToolSystem
does not have an equivalent yet.

Reference distribution:

| Class | HP p50 | HP p90 | damage threshold p50 |
|---|---|---|---|
| props / objects | 100 | 420 | 20 |
| tiles | 160 | 510 | 25 |
| buildables | 100 | 500 | 13 |
| interactives | 100 | 1,000 | 0 |

Proposed hardness table for our six tiers (threshold = minimum damage per hit
required to register; HP = total before the object breaks):

| Hardness tier | Threshold | HP band | Typical object |
|---|---|---|---|
| 1 | 0 | 60–100 | crate, cardboard, plants |
| 2 | 5 | 100–180 | wood fence, furniture |
| 3 | 10 | 180–300 | tile wall, plastic tank |
| 4 | 20 | 300–500 | concrete pillar, metal panel |
| 5 | 30 | 500–800 | reinforced door, machine housing |
| 6 | 45 | 800–1,200 | gatekeeper barricade, reactor shell |

Tool damage must exceed the threshold or the hit shows a "no effect" cue and
deals nothing. That gives each tool tier a hard floor to clear rather than a
soft damage race.

---

## 4. Enemy scale

| Reference | HP p50 | HP p90 | HP max | damage p50 | damage max |
|---|---|---|---|---|---|
| enemies (all) | 110 | 2,400 | 26,000 | 20 | 160 |

A 26,000 HP outlier works in a game with deep upgrade trees. For three zones and
a 3–5 tool tier ladder, keep the ladder shorter and the top end lower:

| Enemy band | HP | Contact damage | Where |
|---|---|---|---|
| Trash | 60–180 | 8–20 | Zone 1–2 |
| Standard | 220–450 | 20–40 | Zone 2–3 |
| Elite | 600–1,100 | 40–60 | Zone 3 |
| Gatekeeper | 2,000–3,500 | 60–90 | one per zone |

Target time-to-kill at the intended tool tier: 4–8 s for trash, 12–20 s for
standard, 25–40 s for elite, 60–120 s for a gatekeeper.

---

## 5. Damage types

Reference usage across actor stat blocks: PIERCING 55, BLUNT 36, SLASHING 21,
POISON 9, EXPLOSIVE 7, PROJECTILE 5, ELECTRIC 4, FIRE 2.

`PROJECTILE` and `HIT_GROUND` there are collision categories, not player-facing
damage types. Our GDD already lists a smaller set — hold it at five:

`BLUNT`, `SLASHING`, `PIERCING`, `EXPLOSIVE`, `ELECTRIC`

Resistances should be sparse: one or two enemies per zone resist one type, so
switching tools matters without turning combat into a lookup table.

---

## 6. Stat modifier scale

The reference names its modifiers by operation, which is worth adopting outright
in `ToolSystem`:

- `<stat>_absolute_increase` — flat add
- `<stat>_percentage_increase` — multiplicative
- `<stat>_vs_tag_<TAG>` — conditional on target tag
- `<stat>_with_damage_type_<TYPE>` — conditional on damage type

Measured magnitudes (median of each family):

| Modifier family | Median | Range |
|---|---|---|
| damage reduction % | 9 | −55 … 22.5 |
| power attack damage % | 30 | 10 … 60 |
| damage % vs one enemy tag | 15–22.5 | 10 … 50 |
| running speed % | 7.5 | 3 … 200 |
| ranged damage % by damage type | 10 | 4 … 80 |
| crit chance (absolute) | 4 | 2.5 … 6 |
| hit points (absolute) | 7 | 5 … 10 |
| knockback (absolute) | 100 | 50 … 150 |

Design rule: a single item should move one stat by 5–30%. Anything over 50% is a
unique item, not a normal drop. Absolute values are small integers, percentages
are multiples of 2.5 — both are readable in a tooltip without decimals.

---

## 7. Crafting and upgrade curve

| Reference | Value |
|---|---|
| recipes | 372 |
| base cost, median | 20 units across 2 material kinds |
| upgrade tier 1–3, median cost | 16–29 units, 2 kinds |
| upgrade tiers in use | 98 recipes reach tier 3, 24 reach tier 4, 1 reaches tier 7 |
| level requirement | clusters at 5, 8, 11, 20, 25, 30, 33, 40; 999 = none |

Proposed shape for our three zones:

| Stage | Base cost | Material kinds | Level gate |
|---|---|---|---|
| Zone 1 craft | 8–16 | 2 | 0–5 |
| Zone 2 craft | 20–40 | 2–3 | 8–16 |
| Zone 3 craft | 45–80 | 3 | 20–30 |

Upgrade depth: cap at 3 steps for tools, 5 for the backpack. The reference's deep
tails (tiers 6–7 with one recipe each) add UI surface for almost no player
benefit at our content volume. Each step should cost roughly 1.4× the previous
one and add one material kind every second step.

Consumables: 2–4 uses, +1 per upgrade level.

---

## 8. What cannot be borrowed and must be measured here

The reference applies damage, resolves armor, and computes its XP curve inside
compiled engine code. Nothing in its script or data layer exposes those formulas,
so there is no number to read — only ours to choose. Decide and record:

1. **Damage application order**: weapon damage → modifier stack → threshold gate
   → resistances → apply. Write it once in `GDD.md` and make the tests assert it.
2. **XP curve**: pick a shape (linear-in-level, or cost × 1.15^level) and put the
   constants in one autoload so tuning is a single-file change.
3. **Loot rolls**: table-driven per object class, seeded, with a pity floor so a
   long dry streak still yields the material the gate needs.

---

## 9. Acceptance checks

Measurable, wired into the existing headless suite:

- [ ] Every mesh in `assets/` reports a triangle count inside its class budget.
- [ ] Debug overlay shows live triangle count; perf test asserts < 45,000.
- [ ] Each of the six hardness tiers has at least one object in-game and a test
      that a sub-threshold hit deals zero damage.
- [ ] Enemy TTK test at intended tier lands inside the band in §4.
- [ ] Modifier naming follows the operation-suffix convention; a test rejects
      unknown suffixes.
- [ ] Recipe costs sit inside the §7 bands; a test fails on a curve outlier.
- [ ] Draw calls per frame ≤ 6 in the representative scene.

---

## 10. Provenance

Reference figures measured 2026-12-15 from an unpacked DYSMANTLE build; the build
and its assets were deleted after extraction. Surviving data:
`/root/dismode/07-3d-assets/index.csv` (mesh counts),
`/root/dismode/04-balance-tables/*.csv` (stat aggregates),
`/root/dismode/03-formulas/formulas.md` (what is script-side vs engine-side).

No reference asset, texture, level file or stat row is included in this
repository. Everything above is a target range chosen by this project.
