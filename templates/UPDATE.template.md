# Update brief: <Game name> / <Update name>

Status: DRAFT | LOCKED (Gate 1, date)

Save each approved brief as `.workflow/updates/YYYY-MM-DD-<short-name>.md`. Amend the GDD body, link this brief from its revision history, and record the change in the Decisions log in `.workflow/STATE.md`.

## 1. Problem and evidence

- Player problem and where it occurs:
- Current GDD section, shipped build and code path:
- Adoption baseline, import and behavior check evidence, if applicable:
- Baseline date range, cohorts, sample sizes and source links:
- D1/D7/D30, average session time, funnel drop-off, economy sources/sinks and balances, errors and crashes:
- Evidence gaps and how to fill them:

## 2. Target metric

- Metric, eligible players and denominator:
- Baseline → expected change:
- Why this change should move it:
- Cohort window, time per player to complete the measured action and decision date:

## 3. Scope and features

Size: small change to existing mechanics | larger feature update
Start at F1 for the first update to an adopted game. If numbered work exists, continue from the highest assigned F-number. Add one block per feature in build order.

### Fn: <name>

- Player-facing behavior:
- Depends on:
- Acceptance criteria:
  - [ ] When ..., then ...
- Out of scope:

## 4. Saved data, economy and regression

- Saved fields, versions, defaults and migration:
- Old/new server reads and writes, cutover and downgrade:
- Existing balances, sources/sinks, inflation and purchasing power:
- Paid items and benefits to preserve or grandfather:
- Retired or repriced product receipt routes and off-sale pass ownership checks:
- First minute for a player returning after two months:
- Regression checks and affected devices or places:

## 5. Rollout and announcement

- Candidate build, known-good build and release owner:
- Config keys, off defaults, eligible audience and refresh point:
- Staging checks and enable/disable order:
- Experiment control, variants, goal, duration and sample check, if used:
- Old-server drain or outdated-only restart, delay and reason:
- Intended audience join and flag-on checks, announcement or event copy, and timing:

## 6. Success and rollback

- First 24–48 hour checks and owner:
- Keep threshold, guardrails and decision date:
- Iterate threshold and next question:
- Rollback trigger, flag or version, owner and validation:
- Preserve valid progress and paid grants during rollback:

## 7. Open questions and defaults

| Question | Default answer |
|----------|----------------|
| | |
