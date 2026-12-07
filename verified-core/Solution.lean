-- Solution.lean: Verified implementation and proofs for Challenge.lean.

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

def riflePierceHardness (toolTier : Nat) : Nat :=
  max 2 (toolTier - 1)

def craftQuality (skillLevel : Nat) : Nat :=
  min 5 (max 1 (1 + skillLevel / 3))

def step (s : ScavengerState) (a : Action) : ScavengerState :=
  match a with
  | .takeDamage dmg =>
      { s with health := s.health - dmg }
  | .heal amt =>
      { s with health := min s.maxHealth (s.health + amt) }
  | .craftMedkit =>
      if s.scrapWood < 3 ∨ s.scrapMetal < 2 then
        s
      else
        { s with
          scrapWood := s.scrapWood - 3
          scrapMetal := s.scrapMetal - 2
          health := min s.maxHealth (s.health + 45) }
  | .craftRifle =>
      if s.hasRifle = true then
        s
      else if s.scrapMetal < 12 ∨ s.copperWire < 4 then
        s
      else
        { s with
          scrapMetal := s.scrapMetal - 12
          copperWire := s.copperWire - 4
          hasRifle := true }
  | .smeltWood =>
      if s.scrapWood < 4 then
        s
      else
        { s with
          scrapWood := s.scrapWood - 4
          scrapMetal := s.scrapMetal + 2 }
  | .upgradeTool2 =>
      if s.toolTier ≠ 1 ∨ s.scrapWood < 8 then
        s
      else
        { s with
          scrapWood := s.scrapWood - 8
          toolTier := 2 }

theorem riflePierceHardness_ge_two (toolTier : Nat) :
    2 ≤ riflePierceHardness toolTier :=
  Nat.le_max_left 2 (toolTier - 1)

theorem riflePierceHardness_le_tier (toolTier : Nat) (h : 2 ≤ toolTier) :
    riflePierceHardness toolTier ≤ toolTier := by
  simp only [riflePierceHardness]
  omega

theorem craftQuality_bounds (skillLevel : Nat) :
    1 ≤ craftQuality skillLevel ∧ craftQuality skillLevel ≤ 5 := by
  simp only [craftQuality]
  omega

theorem craftQuality_monotone (a b : Nat) (h : a ≤ b) :
    craftQuality a ≤ craftQuality b := by
  have hdiv : a / 3 ≤ b / 3 := Nat.div_le_div_right h
  simp only [craftQuality]
  omega

theorem step_preserves_valid (s : ScavengerState) (a : Action)
    (h : s.isValid) : (step s a).isValid := by
  rcases h with ⟨hhp, ht1, ht6⟩
  cases a with
  | takeDamage dmg =>
      refine ⟨?_, ht1, ht6⟩
      simp only [step]
      omega
  | heal amt =>
      refine ⟨?_, ht1, ht6⟩
      simp only [step]
      omega
  | craftMedkit =>
      simp only [step]
      split
      · exact ⟨hhp, ht1, ht6⟩
      · refine ⟨?_, ht1, ht6⟩
        simp only
        omega
  | craftRifle =>
      simp only [step]
      split
      · exact ⟨hhp, ht1, ht6⟩
      · split
        · exact ⟨hhp, ht1, ht6⟩
        · exact ⟨hhp, ht1, ht6⟩
  | smeltWood =>
      simp only [step]
      split
      · exact ⟨hhp, ht1, ht6⟩
      · exact ⟨hhp, ht1, ht6⟩
  | upgradeTool2 =>
      simp only [step]
      split
      · exact ⟨hhp, ht1, ht6⟩
      · refine ⟨hhp, ?_, ?_⟩
        · dsimp only; omega
        · dsimp only; omega

theorem craftRifle_unaffordable_noop (s : ScavengerState)
    (h_no : s.hasRifle = false)
    (h_poor : s.scrapMetal < 12 ∨ s.copperWire < 4) :
    step s Action.craftRifle = s := by
  simp [step, h_no, h_poor]

theorem craftRifle_idempotent (s : ScavengerState)
    (h_has : s.hasRifle = true) :
    step s Action.craftRifle = s := by
  simp [step, h_has]

theorem smeltWood_unaffordable_noop (s : ScavengerState)
    (h_poor : s.scrapWood < 4) :
    step s Action.smeltWood = s := by
  simp [step, h_poor]

theorem smeltWood_conserves_resources (s : ScavengerState)
    (h_rich : 4 ≤ s.scrapWood) :
    (step s Action.smeltWood).scrapWood + 4 = s.scrapWood ∧
    (step s Action.smeltWood).scrapMetal = s.scrapMetal + 2 := by
  have hnot : ¬ s.scrapWood < 4 := by omega
  simp only [step, hnot, ↓reduceIte]
  exact ⟨by omega, trivial⟩

-- Wave 16 (#111): SaveSystem bitsets, atomic BaseSystem economy, and WorldProgression rating.

structure RegionBitsets where
  r1 : Nat → Bool
  r2 : Nat → Bool

def markRegion1 (b : RegionBitsets) (objId : Nat) : RegionBitsets :=
  { b with r1 := fun id => if id = objId then true else b.r1 id }

theorem markRegion1_isolates_r2 (b : RegionBitsets) (objId id : Nat) :
    (markRegion1 b objId).r2 id = b.r2 id :=
  rfl

theorem markRegion1_sets_bit (b : RegionBitsets) (objId : Nat) :
    (markRegion1 b objId).r1 objId = true := by
  simp [markRegion1]

theorem markRegion1_preserves_other (b : RegionBitsets) (objId id : Nat)
    (h : id ≠ objId) :
    (markRegion1 b objId).r1 id = b.r1 id := by
  simp [markRegion1, h]

theorem markRegion1_idempotent (b : RegionBitsets) (objId id : Nat) :
    (markRegion1 (markRegion1 b objId) objId).r1 id = (markRegion1 b objId).r1 id := by
  simp only [markRegion1]
  split <;> rfl

structure BaseEconomy where
  scrapMetal : Nat
  storageMetal : Nat
  structures : Nat
  inRange : Bool

def placeSteelWall (b : BaseEconomy) : BaseEconomy :=
  if b.inRange = false ∨ b.scrapMetal < 8 then
    b
  else
    { b with
      scrapMetal := b.scrapMetal - 8
      structures := b.structures + 1 }

def collectStorage (b : BaseEconomy) : BaseEconomy :=
  { b with
    scrapMetal := b.scrapMetal + b.storageMetal
    storageMetal := 0 }

theorem placeSteelWall_out_of_range_noop (b : BaseEconomy)
    (h_oob : b.inRange = false) :
    placeSteelWall b = b := by
  simp [placeSteelWall, h_oob]

theorem placeSteelWall_conserves_metal (b : BaseEconomy)
    (h_in : b.inRange = true) (h_rich : 8 ≤ b.scrapMetal) :
    (placeSteelWall b).scrapMetal + 8 = b.scrapMetal ∧
    (placeSteelWall b).structures = b.structures + 1 := by
  have hcond : ¬ (b.inRange = false ∨ b.scrapMetal < 8) := by
    simp [h_in]
    omega
  simp only [placeSteelWall, hcond, ↓reduceIte]
  exact ⟨by omega, trivial⟩

theorem collectStorage_conserves_total (b : BaseEconomy) :
    (collectStorage b).scrapMetal + (collectStorage b).storageMetal =
    b.scrapMetal + b.storageMetal := by
  simp only [collectStorage]
  omega

theorem collectStorage_idempotent (b : BaseEconomy) :
    collectStorage (collectStorage b) = collectStorage b := by
  simp [collectStorage]

def expeditionScore (dismantled enemies bosses pois mastered : Nat) (hazard : Bool) : Nat :=
  let base := dismantled * 10 + enemies * 25 + bosses * 250 + pois * 100 + mastered * 300
  if hazard = true then (base * 3) / 2 else base

def expeditionRankCode (score : Nat) : Nat :=
  if score ≥ 1500 then 3
  else if score ≥ 1000 then 2
  else if score ≥ 600 then 1
  else 0

theorem expeditionRankCode_bounds (score : Nat) :
    expeditionRankCode score ≤ 3 := by
  simp only [expeditionRankCode]
  split
  · omega
  · split
    · omega
    · split <;> omega

theorem expeditionRankCode_monotone (a b : Nat) (h : a ≤ b) :
    expeditionRankCode a ≤ expeditionRankCode b := by
  simp only [expeditionRankCode]
  split
  · split
    · omega
    · omega
  · split
    · split
      · omega
      · split
        · omega
        · omega
    · split
      · split
        · omega
        · split
          · omega
          · split <;> omega
      · exact Nat.zero_le _

theorem expeditionScore_hazard_ge (d e b p m : Nat) :
    expeditionScore d e b p m false ≤ expeditionScore d e b p m true := by
  simp [expeditionScore]
  omega

-- Wave 17 (v3.7.0): Boss phase threshold monotonicity and interior sub-zone bitset isolation.

def bossPhaseForHp (hp maxHp : Nat) : Nat :=
  if maxHp = 0 then 1
  else if hp * 4 ≤ maxHp then 3
  else if hp * 2 ≤ maxHp then 2
  else 1

theorem bossPhaseForHp_bounds (hp maxHp : Nat) :
    1 ≤ bossPhaseForHp hp maxHp ∧ bossPhaseForHp hp maxHp ≤ 3 := by
  simp only [bossPhaseForHp]
  split
  · omega
  · split
    · omega
    · split <;> omega

theorem bossPhaseForHp_antitone (hp1 hp2 maxHp : Nat) (h : hp1 ≤ hp2) :
    bossPhaseForHp hp2 maxHp ≤ bossPhaseForHp hp1 maxHp := by
  simp only [bossPhaseForHp]
  by_cases hz : maxHp = 0
  · simp [hz]
  · simp only [hz, ↓reduceIte]
    by_cases h42 : hp2 * 4 ≤ maxHp
    · have h41 : hp1 * 4 ≤ maxHp := by omega
      simp [h42, h41]
    · simp only [h42, ↓reduceIte]
      by_cases h22 : hp2 * 2 ≤ maxHp
      · have h21 : hp1 * 2 ≤ maxHp := by omega
        by_cases h41 : hp1 * 4 ≤ maxHp
        · simp [h22, h41]
        · simp [h22, h41, h21]
      · simp only [h22, ↓reduceIte]
        split
        · omega
        · split <;> omega

structure SubZoneBitsets where
  extR1 : Nat → Bool
  sub : Nat → Bool

def markSubZone (b : SubZoneBitsets) (objId : Nat) : SubZoneBitsets :=
  { b with sub := fun id => if id = objId then true else b.sub id }

theorem markSubZone_isolates_exterior (b : SubZoneBitsets) (objId id : Nat) :
    (markSubZone b objId).extR1 id = b.extR1 id :=
  rfl

theorem markSubZone_sets_bit (b : SubZoneBitsets) (objId : Nat) :
    (markSubZone b objId).sub objId = true := by
  simp [markSubZone]

theorem markSubZone_preserves_other (b : SubZoneBitsets) (objId id : Nat)
    (h : id ≠ objId) :
    (markSubZone b objId).sub id = b.sub id := by
  simp [markSubZone, h]

theorem markSubZone_idempotent (b : SubZoneBitsets) (objId id : Nat) :
    (markSubZone (markSubZone b objId) objId).sub id = (markSubZone b objId).sub id := by
  simp only [markSubZone]
  split <;> rfl
