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
  constructor
  · dsimp only; omega
  · rfl
