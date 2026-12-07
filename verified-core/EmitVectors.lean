import Solution

private def boolJson (b : Bool) : String :=
  if b then "true" else "false"

private def stateJson (s : ScavengerState) : String :=
  s!"\{\"health\":{s.health},\"maxHealth\":{s.maxHealth},\"toolTier\":{s.toolTier},\"scrapWood\":{s.scrapWood},\"scrapMetal\":{s.scrapMetal},\"copperWire\":{s.copperWire},\"hasRifle\":{boolJson s.hasRifle}}"

private def baseJson (b : BaseEconomy) : String :=
  s!"\{\"scrapMetal\":{b.scrapMetal},\"storageMetal\":{b.storageMetal},\"structures\":{b.structures},\"inRange\":{boolJson b.inRange}}"

private def joinComma (xs : List String) : String :=
  String.intercalate "," xs

def main : IO Unit := do
  let pierceCases := [1, 2, 3, 4, 5, 6].map fun t =>
    s!"\{\"toolTier\":{t},\"expected\":{riflePierceHardness t}}"
  let qualityCases := [0, 1, 3, 6, 9, 12, 25].map fun lv =>
    s!"\{\"skillLevel\":{lv},\"expected\":{craftQuality lv}}"
  let stepCases : List (String × ScavengerState × Action) := [
    ("smelt_poor", { health := 80, maxHealth := 100, toolTier := 1, scrapWood := 3, scrapMetal := 1, copperWire := 0, hasRifle := false }, .smeltWood),
    ("smelt_ok", { health := 80, maxHealth := 100, toolTier := 1, scrapWood := 7, scrapMetal := 1, copperWire := 0, hasRifle := false }, .smeltWood),
    ("rifle_poor", { health := 100, maxHealth := 100, toolTier := 1, scrapWood := 0, scrapMetal := 11, copperWire := 4, hasRifle := false }, .craftRifle),
    ("rifle_ok", { health := 100, maxHealth := 100, toolTier := 1, scrapWood := 0, scrapMetal := 12, copperWire := 5, hasRifle := false }, .craftRifle),
    ("rifle_idempotent", { health := 100, maxHealth := 100, toolTier := 1, scrapWood := 0, scrapMetal := 15, copperWire := 6, hasRifle := true }, .craftRifle),
    ("medkit_clamp", { health := 80, maxHealth := 100, toolTier := 1, scrapWood := 3, scrapMetal := 2, copperWire := 0, hasRifle := false }, .craftMedkit),
    ("upgrade_t2", { health := 100, maxHealth := 100, toolTier := 1, scrapWood := 9, scrapMetal := 0, copperWire := 0, hasRifle := false }, .upgradeTool2),
    ("damage_floor", { health := 20, maxHealth := 100, toolTier := 1, scrapWood := 0, scrapMetal := 0, copperWire := 0, hasRifle := false }, .takeDamage 50)
  ]
  let stepJsons := stepCases.map fun (name, s, a) =>
    let out := step s a
    s!"\{\"name\":\"{name}\",\"before\":{stateJson s},\"after\":{stateJson out}}"
  let baseCases : List (String × BaseEconomy × BaseEconomy) := [
    ("wall_oob", { scrapMetal := 20, storageMetal := 0, structures := 0, inRange := false },
      placeSteelWall { scrapMetal := 20, storageMetal := 0, structures := 0, inRange := false }),
    ("wall_poor", { scrapMetal := 7, storageMetal := 0, structures := 0, inRange := true },
      placeSteelWall { scrapMetal := 7, storageMetal := 0, structures := 0, inRange := true }),
    ("wall_ok", { scrapMetal := 20, storageMetal := 0, structures := 0, inRange := true },
      placeSteelWall { scrapMetal := 20, storageMetal := 0, structures := 0, inRange := true }),
    ("collect_once", { scrapMetal := 10, storageMetal := 7, structures := 1, inRange := true },
      collectStorage { scrapMetal := 10, storageMetal := 7, structures := 1, inRange := true }),
    ("collect_twice", { scrapMetal := 10, storageMetal := 7, structures := 1, inRange := true },
      collectStorage (collectStorage { scrapMetal := 10, storageMetal := 7, structures := 1, inRange := true }))
  ]
  let baseJsons := baseCases.map fun (name, b0, b1) =>
    s!"\{\"name\":\"{name}\",\"before\":{baseJson b0},\"after\":{baseJson b1}}"
  let ratingInputs : List (Nat × Nat × Nat × Nat × Nat × Bool) := [
    (0, 0, 0, 0, 0, false),
    (20, 4, 1, 1, 0, false),
    (25, 4, 2, 2, 0, false),
    (30, 8, 3, 2, 1, false),
    (20, 4, 1, 1, 0, true),
    (25, 4, 2, 2, 0, true)
  ]
  let ratingJsons := ratingInputs.map fun (d, e, b, p, m, hz) =>
    let sc := expeditionScore d e b p m hz
    let rk := expeditionRankCode sc
    s!"\{\"dismantled\":{d},\"enemies\":{e},\"bosses\":{b},\"pois\":{p},\"mastered\":{m},\"hazard\":{boolJson hz},\"score\":{sc},\"rankCode\":{rk}}"
  let bossPhaseInputs : List (Nat × Nat) := [
    (140, 140), (71, 140), (70, 140), (36, 140), (35, 140), (0, 140), (100, 0)
  ]
  let bossPhaseJsons := bossPhaseInputs.map fun (hp, maxHp) =>
    s!"\{\"hp\":{hp},\"maxHp\":{maxHp},\"phase\":{bossPhaseForHp hp maxHp}}"
  let emptySub : SubZoneBitsets := { extR1 := fun _ => false, sub := fun _ => false }
  let subzoneInputs : List (Nat × Nat) := [(1, 1), (1, 2), (4, 4), (4, 1)]
  let subzoneJsons := subzoneInputs.map fun (objId, probeId) =>
    let nextSub := markSubZone emptySub objId
    s!"\{\"objId\":{objId},\"probeId\":{probeId},\"subMarked\":{boolJson (nextSub.sub probeId)},\"extMarked\":{boolJson (nextSub.extR1 probeId)}}"
  IO.println "{"
  IO.println s!"  \"rifle_pierce\": [{joinComma pierceCases}],"
  IO.println s!"  \"craft_quality\": [{joinComma qualityCases}],"
  IO.println s!"  \"economy_steps\": [{joinComma stepJsons}],"
  IO.println s!"  \"base_economy\": [{joinComma baseJsons}],"
  IO.println s!"  \"expedition_ratings\": [{joinComma ratingJsons}],"
  IO.println s!"  \"boss_phases\": [{joinComma bossPhaseJsons}],"
  IO.println s!"  \"subzone_isolation\": [{joinComma subzoneJsons}]"
  IO.println "}"
