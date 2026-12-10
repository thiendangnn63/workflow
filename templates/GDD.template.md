# Game Design Document: <Game name>

Status: DRAFT | LOCKED (Gate 1, date) | BASELINE (as shipped, date)

## Revision history

Keep the GDD body current. For each approved update, amend the body and add a row linking to its brief under `updates/`. Start an adopted game's history with `BASELINE (as shipped, date)` and leave its brief cell empty.

| Version | Date | Change | Update brief |
|---------|------|--------|--------------|
| | | | |

## 1. Pitch
Two sentences: what the game is and why someone would play it.

Target player: (age range, what they already play)

## 2. Core loop
- Moment to moment (seconds): what the player is doing with their hands
- Session (minutes): what they're working toward in one sitting
- Long term (days): why they come back

## 3. Progression and economy
| Currency / resource | Sources (how it's earned) | Sinks (what it's spent on) | Saved? |
|---------------------|---------------------------|----------------------------|--------|
| | | | |

Progression steps (levels, unlocks, zones), with rough time to reach each:

Known exploit risks (e.g. trading dupes, AFK farming) and how the design prevents them:

## 4. Features (exactly 6, in build order)
Each feature builds on the earlier ones. Acceptance criteria must be testable statements.

### F1: <name>
- Description:
- Player-facing behavior:
- Acceptance criteria:
  - [ ] When ..., then ...
- Depends on: (earlier features)
- Out of scope:

### F2: <name>
(same fields)

### F3: <name>

### F4: <name>

### F5: <name>

### F6: <name>

## 5. Data model
What is saved per player. Every field: name, type, default, which feature writes it.

| Field | Type | Default | Written by |
|-------|------|---------|------------|
| | | | |

## 6. Monetization
| Item | Type (Game Pass / Developer Product) | Price (Robux) | What it gives | Where it's offered in-game |
|------|--------------------------------------|---------------|---------------|----------------------------|
| | | | | |

Rules: (e.g. no pay-to-win in PvP, all paid items also earnable / not earnable)

## 7. Art and audio
- Visual style:
- Reference images or games (for mood only):
- Reused from `Workflow/assets/`:
- New assets needed:
- Music and SFX direction:

## 8. Platforms and performance
- Platforms: mobile / tablet / PC / console
- Max players per server:
- Performance target: (e.g. 60 fps on a mid-range phone, memory budget)

## 9. Open questions and defaults
Every ambiguity found during ideation, with the answer agents use unless the human overrides it.

| Question | Default answer |
|----------|----------------|
| | |
