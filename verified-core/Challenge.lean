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

-- Wave 16 (#111): SaveSystem bitsets, atomic BaseSystem economy, and WorldProgression rating.

structure RegionBitsets where
  r1 : Nat → Bool
  r2 : Nat → Bool

def markRegion1 (b : RegionBitsets) (objId : Nat) : RegionBitsets := sorry

theorem markRegion1_isolates_r2 (b : RegionBitsets) (objId id : Nat) :
    (markRegion1 b objId).r2 id = b.r2 id := by
  sorry

theorem markRegion1_sets_bit (b : RegionBitsets) (objId : Nat) :
    (markRegion1 b objId).r1 objId = true := by
  sorry

theorem markRegion1_preserves_other (b : RegionBitsets) (objId id : Nat)
    (h : id ≠ objId) :
    (markRegion1 b objId).r1 id = b.r1 id := by
  sorry

theorem markRegion1_idempotent (b : RegionBitsets) (objId id : Nat) :
    (markRegion1 (markRegion1 b objId) objId).r1 id = (markRegion1 b objId).r1 id := by
  sorry

structure BaseEconomy where
  scrapMetal : Nat
  storageMetal : Nat
  structures : Nat
  inRange : Bool

def placeSteelWall (b : BaseEconomy) : BaseEconomy := sorry

def collectStorage (b : BaseEconomy) : BaseEconomy := sorry

theorem placeSteelWall_out_of_range_noop (b : BaseEconomy)
    (h_oob : b.inRange = false) :
    placeSteelWall b = b := by
  sorry

theorem placeSteelWall_conserves_metal (b : BaseEconomy)
    (h_in : b.inRange = true) (h_rich : 8 ≤ b.scrapMetal) :
    (placeSteelWall b).scrapMetal + 8 = b.scrapMetal ∧
    (placeSteelWall b).structures = b.structures + 1 := by
  sorry

theorem collectStorage_conserves_total (b : BaseEconomy) :
    (collectStorage b).scrapMetal + (collectStorage b).storageMetal =
    b.scrapMetal + b.storageMetal := by
  sorry

theorem collectStorage_idempotent (b : BaseEconomy) :
    collectStorage (collectStorage b) = collectStorage b := by
  sorry

def expeditionScore (dismantled enemies bosses pois mastered : Nat) (hazard : Bool) : Nat := sorry

def expeditionRankCode (score : Nat) : Nat := sorry

theorem expeditionRankCode_bounds (score : Nat) :
    expeditionRankCode score ≤ 3 := by
  sorry

theorem expeditionRankCode_monotone (a b : Nat) (h : a ≤ b) :
    expeditionRankCode a ≤ expeditionRankCode b := by
  sorry

theorem expeditionScore_hazard_ge (d e b p m : Nat) :
    expeditionScore d e b p m false ≤ expeditionScore d e b p m true := by
  sorry

-- Wave 17 (v3.7.0): Boss phase threshold monotonicity and interior sub-zone bitset isolation.

/-- Matches EnemyBossBehaviors.get_boss_phase(hp, max_hp): 1 (>50%), 2 (<=50%), 3 (<=25%). -/
def bossPhaseForHp (hp maxHp : Nat) : Nat := sorry

theorem bossPhaseForHp_bounds (hp maxHp : Nat) :
    1 ≤ bossPhaseForHp hp maxHp ∧ bossPhaseForHp hp maxHp ≤ 3 := by
  sorry

theorem bossPhaseForHp_antitone (hp1 hp2 maxHp : Nat) (h : hp1 ≤ hp2) :
    bossPhaseForHp hp2 maxHp ≤ bossPhaseForHp hp1 maxHp := by
  sorry

structure SubZoneBitsets where
  extR1 : Nat → Bool
  sub : Nat → Bool

def markSubZone (b : SubZoneBitsets) (objId : Nat) : SubZoneBitsets := sorry

theorem markSubZone_isolates_exterior (b : SubZoneBitsets) (objId id : Nat) :
    (markSubZone b objId).extR1 id = b.extR1 id := by
  sorry

theorem markSubZone_sets_bit (b : SubZoneBitsets) (objId : Nat) :
    (markSubZone b objId).sub objId = true := by
  sorry

theorem markSubZone_preserves_other (b : SubZoneBitsets) (objId id : Nat)
    (h : id ≠ objId) :
    (markSubZone b objId).sub id = b.sub id := by
  sorry

theorem markSubZone_idempotent (b : SubZoneBitsets) (objId id : Nat) :
    (markSubZone (markSubZone b objId) objId).sub id = (markSubZone b objId).sub id := by
  sorry
