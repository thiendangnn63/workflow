# Roblox AI Game Workflow

Read this if you are an agent (Claude Code, Codex or any other) working in a repo that points here, or in this folder itself.

## What this folder is

A staged workflow for building Roblox games, where Claude Code and Codex build a game from a design the human approved, with the human stepping in only at stage gates and for hands-on testing. This folder holds the shared parts: skills, templates, reusable assets, model routing notes. Each game lives in its own repo; its working state lives in that repo's `.workflow/` folder.

Full design and rationale: `IMPLEMENTATION_PLAN.md` in this folder.

## Stages

| # | Stage | What happens | Ends with |
|---|-------|--------------|-----------|
| 1 | Ideation | Human's rough idea becomes a detailed, locked design doc (`GDD.md`) with 6 features F1–F6 | Gate 1: human approves the GDD |
| 2 | Development | Claude Code (orchestrator) and Codex build F1–F6 one at a time: split, build in parallel, hand off, merge, review | Gate 2: human plays the build |
| 3 | Testing | Automated tests plus human tests, all in one checklist | Gate 3: human signs off the checklist |
| 4 | Polish | Fixed polish checklist plus anything raised in testing | Gate 4: human finds nothing blocking release |
| 5 | Release | Monetization, data, compliance, store page, final checks | Gate 5: human publishes |

Stage 0 (skill research) runs once to fill `skills/` and is refreshed when Roblox changes something important.

For a live update, use the [game design skill](skills/roblox-game-design/SKILL.md) and take the [update brief](templates/UPDATE.template.md) to Gate 1.

## Where things are

In this folder:
- `skills/`: Roblox skills, one folder per topic (being built); `skills/README.md` lists them and their status
- `templates/`: files copied into each game repo's `.workflow/` at kickoff
- `assets/` and `assets/ASSETS.md`: reusable assets and their catalog (being built)
- `routing/ROUTING.md`: which agent does which kind of task (being built)
- `scripts/`: `kickoff` starts a game repo (`./scripts/kickoff MyGame` in Git Bash, `.\scripts\kickoff.ps1 MyGame` in PowerShell; `--adopt` adds missing files to an existing game, `--no-install` skips Rokit and Lune). `install-skills` links every skill into `~/.claude/skills` and `~/.agents/skills` (`bash scripts/install-skills --junction-only`; `--uninstall` before moving this folder). `feature-start` is still to be built. The check script ships in the skeleton as `.lune/check.luau`

In a game repo:
- `.workflow/STATE.md`: current stage, current feature, decisions, blockers. **Read it first.**
- `.workflow/GDD.md` holds the current design and its revision history. Build to it.
- `.workflow/features/Fn/`: spec and contract (`FEATURE.md`), handoffs (`claude.md`, `codex.md`), `merge.md`, `sessions.md`
- `.workflow/TEST_CHECKLIST.md`, `POLISH_CHECKLIST.md`, `RELEASE_CHECKLIST.md`

## Rules every agent follows

1. Read `.workflow/STATE.md` before doing anything, and update it before you stop.
2. Build to the GDD. If it doesn't answer your question, pick the option most consistent with it, log the decision in `STATE.md`, and keep going. Stop for the human only when the choice is expensive to reverse: saved data schema, monetization, or player-visible behavior that contradicts the GDD.
3. Only edit files your task owns (listed in `FEATURE.md`). If you need a change outside them, say so in your handoff instead.
4. Write your handoff (`features/Fn/<agent>.md`) before you stop, even if the work is unfinished.
5. Run `lune run check` before you call anything done.
6. Never tick `[human]` items in any checklist.
7. Never publish the game, create paid products, or spend money.
8. Every workflow repo uses the personal GitHub account `thiendangnn63`: remote `git@github.com-personal:<owner>/<repo>.git`, `user.name`/`user.email` set in the repo only (never global). Never push to any other account.
9. Every third-party asset needs a source and a license line before it is used.
10. Use Roblox Studio MCP for Studio edits, inspection, playtests, and captures. Leave desktop input and window focus to the user. If MCP cannot perform a step, continue from repo-local files or offline previews and report the remaining Studio check.
