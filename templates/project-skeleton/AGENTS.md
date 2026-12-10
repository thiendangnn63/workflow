# AGENTS.md

This game is built with the BOBLO workflow. Read `C:/Users/PC/Documents/BOBLO/Workflow/WORKFLOW.md`
first, then `.workflow/STATE.md` to see where the project is.

## Setup (fresh checkout)

    rokit install
    wally install        # only once wally.toml has dependencies

## Commands

- `lune run check`: every check an agent must pass before handing off (format, lint, build, unit tests).
- `lune run test`: unit tests only (`tests/*.spec.luau`, plain Luau, no engine).
- `rojo serve`: live-sync into Roblox Studio for playtesting.
- `stylua src tests .lune`: format.

## Layout

- `src/shared` → `ReplicatedStorage.Shared`
- `src/server` → `ServerScriptService.Server`
- `src/client` → `StarterPlayer.StarterPlayerScripts.Client`
- `Packages` (Wally) → `ReplicatedStorage.Packages`

`.server.luau` and `.client.luau` files are Scripts and LocalScripts; other `.luau` files are ModuleScripts.
Keep game logic that does not need the engine in plain modules so `tests/` can cover it.
