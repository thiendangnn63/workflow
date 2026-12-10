# Roblox AI Game Workflow: Implementation Plan

How to build this folder into a reusable workflow where Claude Code and Codex take a game idea from a rough design to a released Roblox experience, with the human stepping in only at stage gates and for hands-on testing.

Stages: **0. Skill research** (one-time, then refreshed) → **1. Ideation** → **2. Development** → **3. Testing** → **4. Polish** → **5. Release**.

---

## 1. Folder layout

This folder is the workflow itself. Each game lives in its own repo elsewhere (for example `BOBLO/<GameName>/`) and points back here.

```
Workflow/
├── WORKFLOW.md                # Entry point for agents from other repos (section 9)
├── IMPLEMENTATION_PLAN.md     # This file
├── skills/                    # Roblox skills, one folder each, SKILL.md inside
│   ├── roblox-architecture/
│   ├── roblox-networking/
│   ├── roblox-datastore/
│   ├── roblox-ui/
│   ├── roblox-testing/
│   ├── roblox-monetization/
│   ├── roblox-performance/
│   ├── roblox-release/
│   └── roblox-visual-modelling/  # built by Codex outside stage 0
├── research/                  # Raw notes and sources from skill research (stage 0)
├── templates/                 # Copied into each game repo at kickoff
│   ├── STATE.template.md
│   ├── GDD.template.md
│   ├── FEATURE.template.md
│   ├── HANDOFF.template.md
│   ├── MERGE.template.md
│   ├── SESSIONS.template.md
│   ├── TEST_CHECKLIST.template.md
│   ├── POLISH_CHECKLIST.md
│   ├── RELEASE_CHECKLIST.md
│   └── project-skeleton/      # Rojo + Wally + Selene + StyLua + test runner setup
├── assets/                    # Reusable assets (models, sounds, UI, modules)
│   └── ASSETS.md              # Catalog: what each asset is, where it came from, license
├── routing/
│   └── ROUTING.md             # Which agent/model does which kind of task (section 5.1)
└── scripts/                   # Kickoff, feature-loop and test helpers
```

Each game repo gets a `.workflow/` folder at kickoff holding its state:

```
<GameRepo>/.workflow/
├── GDD.md                 # Locked design from ideation
├── STATE.md               # Current stage, current feature, blockers, decisions log
├── features/F1..F6/       # FEATURE.md (spec + contract), claude.md, codex.md (handoffs), merge.md
├── TEST_CHECKLIST.md
├── POLISH_CHECKLIST.md
└── RELEASE_CHECKLIST.md
```

`STATE.md` is what lets an agent pick up after a crash, a new session, or a context reset without asking the human where things stand.

---

## 2. Tooling prerequisites

Already installed on this machine: `rojo`, `wally`, `selene` (via rokit), `codex` CLI, Claude Code with the `roblox-development` and `codex` plugins.

To add:

| Tool | Purpose |
|------|---------|
| `stylua` (rokit) | Formatter, so both agents produce identically formatted Luau and merges stay clean |
| `lune` (rokit) | Run pure-Luau unit tests outside Studio, fast enough for every commit |
| Jest-Lua (Wally package) | Unit/integration tests that need the Roblox engine, run inside Studio or a place |
| `run-in-roblox` or Open Cloud Luau Execution | Run the engine-side test suite headlessly from a script |
| Roblox Studio MCP server | Lets agents inspect and drive Studio (play-solo, read output, check instances) |
| git + worktrees | Each agent works in its own worktree so they never touch the same checkout |

Every project using this workflow uses the personal GitHub account `thiendangnn63`: remotes use the SSH host `github.com-personal`, and `user.name`/`user.email` are set per repo (never in the global config).

---

## 3. Stage 0: Skill research

Done once to seed `skills/`, then re-run when Roblox ships something that changes how things are built (new APIs, policy changes, deprecations).

**Steps**

1. Claude Code runs the `anthropic-skills:deep-research` skill once per topic in the `skills/` list above. Sources: Roblox Creator Hub docs, Luau docs, DevForum announcements, well-known open-source Roblox codebases. Raw findings go to `research/<topic>.md` with links.
2. Codex reads the same research file and writes a critique: anything outdated, wrong, or missing. Disagreements get resolved by checking the official docs, not by vote.
3. Each topic is distilled into `skills/<topic>/SKILL.md` using `superpowers:writing-skills` / `anthropic-skills:skill-creator`. A skill is short: when to use it, the rules, the common mistakes, and links to references. Long material goes into `skills/<topic>/references/`.
4. Build on the existing global `roblox-development` skill instead of duplicating it. The new skills cover what it does not: this workflow's architecture conventions, monetization, release.
5. Install the skills so both agents see them: symlink into `~/.claude/skills/` for Claude Code, and reference them from `AGENTS.md` in each game repo for Codex.

**Skill topics and what each must answer**

- **architecture**: folder layout under Rojo, server/client/shared split, module patterns, how features plug in without touching each other.
- **networking**: RemoteEvents/Functions, server authority, validating every client request, rate limiting.
- **datastore**: ProfileStore-style session locking, schema versioning and migrations, never losing player data.
- **ui**: scaling across phone/tablet/PC/console, input types, a shared UI component set.
- **testing**: Lune vs Jest-Lua split, how to make game logic testable (pure modules, injected services), headless runs.
- **monetization**: Developer Products vs Game Passes, idempotent `ProcessReceipt`, pricing norms.
- **performance**: MicroProfiler, script activity, streaming, part counts, mobile memory budgets.
- **release**: experience questionnaire / maturity labels, thumbnails and icon specs, place settings, analytics, rollback plan.
- **visual-modelling**: being written by Codex as its own piece of work, not through the research steps above. When it lands it still gets step 2 (the other agent reviews it) and the test prompt below.

**Done when:** every topic has a SKILL.md that both agents have reviewed, and a short test prompt per skill shows the agent actually applies it.

---

## 4. Stage 1: Ideation

**Goal:** turn the human's rough idea into a design detailed enough that agents can build all of it without asking.

**Input:** the human's initial design, in any form (notes, sketches, a voice memo transcript).

**Steps**

1. Claude Code runs `superpowers:brainstorming` with the human. One question at a time. This is the main stretch where the human is expected to answer questions; front-load them here so development does not need them.
2. Fill `GDD.template.md`:
   - Pitch (two sentences) and target player
   - Core loop (what the player does minute to minute, session to session)
   - Progression, economy, and every currency with its sources and sinks
   - Exactly **6 main features (F1–F6)**, ordered so each builds on the previous ones. Each has: description, player-facing behavior, acceptance criteria written as testable statements, out-of-scope list
   - Data model (what is saved per player)
   - Monetization plan (what is sold, where it shows up) so release does not bolt it on later
   - Art/audio direction and which existing `assets/` to reuse
   - Platforms (mobile/PC/console) and performance targets
   - **Open questions → defaults**: every ambiguity gets a default answer the agents will use unless the human overrides it
3. Codex reviews the draft GDD as an adversary: find contradictions, missing edge cases, features that can't be tested, economy exploits. Claude Code folds the fixes in.
4. Human reads the final GDD and approves. **Gate 1.** The GDD is then committed and treated as locked; changes after this go through a short "design change" entry in `STATE.md`.

**Rule for later stages:** if an agent hits a question the GDD doesn't answer, it picks the option most consistent with the GDD, logs the decision in `STATE.md`, and keeps going. It only stops for the human when the choice is expensive to reverse (data schema, monetization, anything player-visible that contradicts the GDD).

---

## 5. Stage 2: Development

### 5.1 Model routing research

Before the first feature, the orchestrator (Claude Code) researches current strengths of the available models on the kinds of tasks this game needs, and writes `routing/ROUTING.md`. Repeat when either tool ships a new model.

`ROUTING.md` holds a table like this, filled in from the research and then corrected from real results after each game:

| Task type | Assigned to | Why |
|-----------|-------------|-----|
| Server systems, data, networking, cross-module design | _(from research)_ | |
| Well-specified isolated modules, utilities, algorithms | _(from research)_ | |
| UI scripting and layout | _(from research)_ | |
| Writing tests for the other agent's code | the other agent | Fresh eyes catch more |
| Merge and integration | Claude Code (orchestrator) | One owner for the shared branch |
| Code review of the merge | whichever agent did not merge | |

Keep a "lessons" column updated after each feature: if one agent kept failing a task type, move that task type.

### 5.2 Roles

- **Claude Code is the orchestrator.** It reads `STATE.md`, splits each feature, launches Codex (`codex exec` in its worktree, or through the `codex:rescue` plugin agent), merges, and updates state. One orchestrator avoids the two agents fighting over the shared branch.
- **Codex is a peer worker and the reviewer** of Claude Code's work and of every merge.

**Codex sessions.** `codex exec` starts a new session on every call, so the orchestrator controls when context carries over:

- **New feature:** start a fresh session (`codex exec "<task>"` from the Codex worktree). The spec, contract and handoffs carry everything Codex needs, and a clean start keeps old context from adding tokens.
- **Same feature, follow-up work** (fix requests during merge, review findings): resume that feature's session with `codex exec resume <session-id> "<request>"` so Codex still knows what it just built.
- **Record session IDs** in `.workflow/features/Fn/sessions.md` (one line per session: id, purpose, date). Resume by ID, not `--last`; `--last` picks the newest session in the folder, which can be the wrong one if anything else ran there.
- **The human** is not in the loop during development, except when an agent logs a blocker that matches the "expensive to reverse" rule above.

### 5.3 The feature loop (repeat for F1 → F6)

```
main ──► feature/F1 ──► feature/F1-claude ─┐
                    └─► feature/F1-codex  ─┴─► merge into feature/F1 ──► tests green ──► merge to main
main (now has F1) ──► feature/F2 ... (same loop)
```

1. **Spec and contract.** Claude Code writes `.workflow/features/Fn/FEATURE.md` from the GDD:
   - the acceptance criteria copied from the GDD
   - the **interface contract**: module names, public functions and their signatures, RemoteEvent names and payloads, data schema changes
   - the **task split**: one task per agent, chosen using `ROUTING.md`, with **file ownership**: which files/folders each agent may create or edit. Shared files (contract types, config) are written by the orchestrator *before* the split.

   The contract and file ownership are what make merges easy. If two tasks would need to edit the same file, the split is wrong; re-split.
2. **Branch.** Create `feature/Fn` from `main`, then `feature/Fn-claude` and `feature/Fn-codex` from it, each in its own git worktree.
3. **Build in parallel.** Each agent implements its task with tests (`superpowers:test-driven-development`), runs `stylua`, `selene`, and the tests locally, and commits.
4. **Handoff.** Each agent writes `.workflow/features/Fn/<agent>.md` from `HANDOFF.template.md`: what was built, which contract functions are implemented, deviations from the contract and why, known gaps, how to test it. This file is how the agents "talk"; they never need to share a session.
5. **Merge negotiation.** Claude Code reads both handoffs and:
   - if a deviation from the contract breaks the other side, it asks the deviating agent to fix it on its own branch (sending Codex the specific request via `codex exec`), rather than patching it during merge
   - merges both branches into `feature/Fn`, resolving any conflicts
   - writes `merge.md`: what conflicted, how it was resolved, what changed from either handoff
6. **Review.** Codex reviews the merge diff of `feature/Fn` against `main` with the acceptance criteria in hand. Findings go back to the owning agent. Loop until clean (cap at 3 rounds; after that, log it as a blocker for the human).
7. **Integrate.** Full automated suite passes on `feature/Fn` → merge to `main` → tag `Fn-done` → update `STATE.md` (feature done, lessons for `ROUTING.md`, any new test-checklist items) → start F(n+1) from the new `main`.

Agents add every human-testable behavior they build to `TEST_CHECKLIST.md` as they go, so stage 3 starts with the list already written.

**Done when:** F1–F6 are on `main`, all tagged, automated suite green. **Gate 2:** human plays the build for 15–30 minutes before testing starts in earnest.

### 5.4 Helper scripts to write

- `scripts/kickoff <game-name> [target-directory] [repo-name]` (or `.\scripts\kickoff.ps1`) — done. Copies the skeleton and workflow templates, sets repo-local git identity and remote for the personal account `thiendangnn63`, runs `rokit install` and `lune run check`. `--adopt` keeps existing files and git settings and adds `.workflow/UPDATE.md`; `--no-install` skips the tool steps. Creating the GitHub repo, committing and pushing stay manual.
- `scripts/install-skills` — done. Links every `skills/<name>` into `~/.claude/skills` and `~/.agents/skills` as directory junctions; `--uninstall` removes only those.
- `scripts/feature-start Fn` — create the three branches and two worktrees.
- `lune run check` (lives in the game repo as `.lune/check.luau`, from the skeleton) — `stylua --check`, `selene`, `rojo build`, Lune tests, engine tests (not wired yet); prints progress (done/total, elapsed) and exits non-zero on any failure. Both agents run the same script, so "it passes" means the same thing for both.

---

## 6. Stage 3: Testing

All tests live in one file, `.workflow/TEST_CHECKLIST.md`, that both agents and the human tick off.

**Format**

```markdown
## F3 Shop
- [x] [auto] Buying an item with enough coins deducts the price  — tests/shop.spec.luau
- [x] [auto] Buying with too few coins is rejected server-side     — tests/shop.spec.luau
- [ ] [human] Shop UI fits on a phone screen in portrait
- [ ] [human] Purchase sound plays once, not twice
- [ ] [auto→human] Spamming the buy remote 50×/s doesn't dupe items (script exists, needs a 2-client run)
```

`[auto]` items are ticked only by the test runner passing. `[human]` items are ticked only by the human (agents may not tick them). When the human finds a bug, they add a `[human]` line with what went wrong; an agent turns it into a failing automated test first, then fixes it (`superpowers:systematic-debugging`).

**Automated layers**

1. Lint and format (`selene`, `stylua --check`).
2. Pure-logic unit tests in Lune: economy math, inventory rules, data migrations.
3. Engine tests with Jest-Lua run headlessly: services, remotes, data save/load with a mock DataStore.
4. Scripted play-tests through Studio MCP where possible: start a play session, fire inputs, read server state.
5. Exploit checks: every remote fed bad types, huge values, and high rates.

**Human layers:** feel and fun, UI on real devices (phone, tablet, PC, controller), multi-player behavior with 2+ real clients, anything visual.

**Done when:** every line is ticked, or explicitly deferred with a reason. **Gate 3:** human signs off.

---

## 7. Stage 4: Polish

`POLISH_CHECKLIST.md` is a fixed list (copied from `templates/`) plus anything raised during testing. Work is split between agents using `ROUTING.md`, using the same branch/handoff/merge loop as development but with smaller tasks.

Categories:

- **Game feel**: feedback on every action (sound, tween, particle), camera, input responsiveness.
- **UI**: consistent styling from the shared UI kit, scaling on all devices, loading screen, tooltips, error messages a player can act on.
- **Onboarding**: first 60 seconds teach the core loop without text walls.
- **Audio**: music, SFX levels balanced, mute setting.
- **Performance**: MicroProfiler pass on a low-end phone profile, memory under budget, no per-frame allocations in hot paths.
- **Robustness**: rejoin mid-action, server shutdown saves data (`BindToClose`), lag and packet loss.
- **Accessibility**: readable text sizes, colorblind-safe indicators, not relying on sound alone.
- **Content pass**: typos, placeholder art/text removed, every asset in `ASSETS.md` with a license.

**Done when:** checklist complete, human plays a full session and finds nothing they'd block release on. **Gate 4.**

---

## 8. Stage 5: Release

`RELEASE_CHECKLIST.md`, worked through by an agent with the human doing anything that needs the Creator Dashboard or money.

- **Monetization**: Developer Products and Game Passes created on the dashboard (human), IDs wired into a single config module, `ProcessReceipt` is idempotent and tested (purchase granted exactly once even on retry or server crash), prices match the GDD.
- **Data**: DataStore schema version recorded, migration path tested from every earlier version, a backup/rollback plan written down.
- **Compliance**: experience questionnaire / maturity label filled in, text filtering on all player-entered text, no policy-violating content.
- **Store page**: icon, thumbnails, description, genre, supported devices, social links.
- **Settings**: place permissions, private servers, max players, streaming settings, API access flags as intended.
- **Analytics**: key funnel events (join, tutorial done, first purchase, session length) firing.
- **Final run**: full automated suite on the exact build being published; smoke test on the live place after publish.
- **Post-launch**: watch error logs and analytics for the first 24–48 hours; hotfixes go through a short version of the feature loop.

**Done when:** published, smoke test passes. **Gate 5:** the human presses publish. Agents prepare everything up to that click but do not publish or create paid items themselves.

---

## 9. Reusable assets

`assets/` holds anything worth using in a second game: models, meshes, sounds, UI components, and generic Luau modules (data wrapper, remote wrapper, UI kit).

`assets/ASSETS.md` has one entry per asset:

```markdown
### ui/Button
- What: Rounded button with hover/press tweens, scales for touch
- Path: assets/ui/Button.rbxm (or assets/modules/Button.luau)
- Roblox asset ID: (if uploaded)
- Source: made in-house for <Game> / Creator Store asset <id> / author
- License: own work / Creator Store terms / CC-BY ... (link)
- Used in: <Game1>, <Game2>
- Notes: depends on modules/Tween
```

Rules:
- No asset enters this folder without a filled **Source** and **License** line. Per the global instruction, a subagent checks the license of any third-party model or data before it is used.
- When a game produces something reusable, the agent strips game-specific bits and adds it here at the end of polish.

---

## 10. `WORKFLOW.md` for agents in other repos

A short file at the root of this folder that any agent on this machine can read to understand it. Game repos point to it from their own `CLAUDE.md` / `AGENTS.md` with one line: `This project follows the workflow in C:/Users/PC/Documents/BOBLO/Workflow/WORKFLOW.md`.

It should say, in under a page:

1. What this folder is: a staged Roblox development workflow shared by Claude Code and Codex.
2. The 5 stages with one line each, and the gate that ends each.
3. Where state lives in a game repo (`.workflow/STATE.md`) and that an agent must read it first and update it before stopping.
4. Where the skills, templates, assets catalog and `ROUTING.md` are.
5. The non-negotiables: stay inside your file ownership, write a handoff before you stop, never tick `[human]` items, never publish or create paid products, never push without the account set in `STATE.md`.

---

## 11. Build order for this folder

1. Write `WORKFLOW.md` and the `templates/*.md` files (they're mostly the sections above, turned into fill-in forms).
2. ~~Build `templates/project-skeleton/`~~ Done: rokit (adds StyLua 2.6.0, Lune 0.11.2), Rojo layout, Wally, Selene, StyLua, a Lune unit-test runner and `lune run check`, green on the empty skeleton. Jest-Lua engine tests are still to wire (needs a headless runner; decide in skill research).
3. Run stage 0 skill research and install the skills.
4. Run model routing research and write `routing/ROUTING.md`.
5. Write `scripts/kickoff` and `scripts/feature-start`.
6. Seed `assets/` with anything reusable from `RandomRNG_v0`, each with a license line.
7. Dry run: take a tiny game idea (one or two features) through all five stages. Fix whatever in the templates or scripts caused an agent to stop and ask. Then use it on the real game.
