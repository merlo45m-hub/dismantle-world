# Development Loop — Build, Refine, Polish

Every change to Dismantle World goes through this issue-driven loop. It sits on
top of [VERIFICATION_LOOP.md](VERIFICATION_LOOP.md), which defines the gates.

## One cycle

1. **Measure.** Run the gates on the VPS against current `main` and record the
   result (pass count, failures, engine errors) in the cycle log below.
2. **File.** Every defect or planned step gets a GitHub issue labelled
   `dev-loop`, with the evidence and a "Done when" line. Failures that share a
   root cause share one issue.
3. **Build.** Work each issue on a short branch `loop/<issue>-<slug>`. One
   logical change per commit, Conventional Commit message, `Refs #N`.
4. **Verify.** Push the branch, check it out on the VPS
   (`git fetch origin <branch> && git checkout -B verify FETCH_HEAD`) and run:
   - `python3 tools/gd_lint.py` (local)
   - `godot --headless --path . --check-only --quit`
   - `godot --headless --path . -s res://tools/headless_smoke.gd` → `SMOKE_PASS`
   - `godot --headless --path . -s res://tests/gameplay_verification.gd` → no new `[FAIL]`, no `SCRIPT ERROR`
5. **Land.** Fast-forward `main`, push, wait for CI green, delete the branch,
   close the issue with the commit SHA and the measured result.
6. **Refine and polish.** Re-measure. New findings become new issues. Update
   [HANDOFF.md](HANDOFF.md) and the cycle log, then start the next cycle.

## Priority order

1. Broken gates (tests that cannot run, CI that cannot fail).
2. Failing assertions and engine errors (leaks, warnings at boot).
3. Structure (splitting oversized scripts) so later work is cheaper.
4. Content depth (bosses, biomes, assets) per [GDD.md](GDD.md) and [ART_BIBLE.md](ART_BIBLE.md).

## Cycle log

| Cycle | Date | Baseline | Gameplay suite | Issues filed | Issues closed |
|-------|------|----------|----------------|--------------|---------------|
| 1 | 2026-12-05 | a0e9f61 | parse error (0 run) → 284 pass / 23 fail | #48–#54 | #48 |
