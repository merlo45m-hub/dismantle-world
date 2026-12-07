import Solution

private def boolJson (b : Bool) : String :=
  if b then "true" else "false"

private def stateJson (s : ScavengerState) : String :=
  s!"\{\"health\":{s.health},\"maxHealth\":{s.maxHealth},\"toolTier\":{s.toolTier},\"scrapWood\":{s.scrapWood},\"scrapMetal\":{s.scrapMetal},\"copperWire\":{s.copperWire},\"hasRifle\":{boolJson s.hasRifle}}"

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
  IO.println "{"
  IO.println s!"  \"rifle_pierce\": [{joinComma pierceCases}],"
  IO.println s!"  \"craft_quality\": [{joinComma qualityCases}],"
  IO.println s!"  \"economy_steps\": [{joinComma stepJsons}]"
  IO.println "}"
