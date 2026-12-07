-- Challenge.lean: Locked formal specification for Dismantle World core state math.
-- Verified against Solution.lean via `con-leche --olean --compare`.

structure ScavengerState where
  health : Nat
  maxHealth : Nat
  toolTier : Nat
  scrapWood : Nat
  scrapMetal : Nat
  copperWire : Nat
  hasRifle : Bool

inductive Action where
  | takeDamage (dmg : Nat)
  | heal (amt : Nat)
  | craftMedkit
  | craftRifle
  | smeltWood
  | upgradeTool2

def ScavengerState.isValid (s : ScavengerState) : Prop :=
  s.health ≤ s.maxHealth ∧ 1 ≤ s.toolTier ∧ s.toolTier ≤ 6

/-- Matches BoltProjectile.get_pierce_hardness(): maxi(2, tool_tier - 1). -/
def riflePierceHardness (toolTier : Nat) : Nat := sorry

/-- Matches CraftingSystem.craft(): clampi(1 + int(skill_level / 3), 1, 5). -/
def craftQuality (skillLevel : Nat) : Nat := sorry

/-- Pure state transition for Dismantle World core survival/economy actions. -/
def step (s : ScavengerState) (a : Action) : ScavengerState := sorry

theorem riflePierceHardness_ge_two (toolTier : Nat) :
    2 ≤ riflePierceHardness toolTier := by
  sorry

theorem riflePierceHardness_le_tier (toolTier : Nat) (h : 2 ≤ toolTier) :
    riflePierceHardness toolTier ≤ toolTier := by
  sorry

theorem craftQuality_bounds (skillLevel : Nat) :
    1 ≤ craftQuality skillLevel ∧ craftQuality skillLevel ≤ 5 := by
  sorry

theorem craftQuality_monotone (a b : Nat) (h : a ≤ b) :
    craftQuality a ≤ craftQuality b := by
  sorry

theorem step_preserves_valid (s : ScavengerState) (a : Action)
    (h : s.isValid) : (step s a).isValid := by
  sorry

theorem craftRifle_unaffordable_noop (s : ScavengerState)
    (h_no : s.hasRifle = false)
    (h_poor : s.scrapMetal < 12 ∨ s.copperWire < 4) :
    step s Action.craftRifle = s := by
  sorry

theorem craftRifle_idempotent (s : ScavengerState)
    (h_has : s.hasRifle = true) :
    step s Action.craftRifle = s := by
  sorry

theorem smeltWood_unaffordable_noop (s : ScavengerState)
    (h_poor : s.scrapWood < 4) :
    step s Action.smeltWood = s := by
  sorry

theorem smeltWood_conserves_resources (s : ScavengerState)
    (h_rich : 4 ≤ s.scrapWood) :
    (step s Action.smeltWood).scrapWood + 4 = s.scrapWood ∧
    (step s Action.smeltWood).scrapMetal = s.scrapMetal + 2 := by
  sorry
