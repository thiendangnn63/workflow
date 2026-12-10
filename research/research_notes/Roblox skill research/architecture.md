# Roblox codebase architecture with Rojo (as of 2026-12-10)

Scope: folder layout, module/bootstrap patterns, feature plug-in for parallel branches, require-by-string, strict typing and luau-lsp, testability. Toolchain assumed: Rojo 7.7, Wally, Selene, StyLua, Lune, Jest-Lua, pure Luau.

"Local test" below means I ran it on this machine on 2026-12-10 with Rojo 7.7.0 and Lune 0.11.2 (rokit tool-storage) in a throwaway project. It is primary evidence for those versions only.

## 1. Folder layout under Rojo and how features are organised

### Takeaway
The common, docs-endorsed shape is one source root per DataModel container (`src/server` → ServerScriptService, `src/client` → StarterPlayer.StarterPlayerScripts, `src/shared` → ReplicatedStorage), one entry Script and one entry LocalScript, and feature modules in a dedicated folder (`Services/`, `Controllers/`). For parallel agents, organise by feature, one folder per feature with `init.luau`, rather than by layer.

### Cited Findings
- Roblox's own Plant reference project uses `ReplicatedFirst/Source` (loading screen plus the `start` LocalScript, "the entry point for all client-side code"), `ReplicatedStorage/{Dependencies,Instances,Source}` (third-party libs, prefabs, shared code), one Script in `ServerScriptService` as "the entry point for all server-side code", and `ServerStorage/{Instances,Source}` for server-only code and templates. — [Plant reference project](https://create.roblox.com/docs/resources/plant-reference-project) (source: [creator-docs repo](https://github.com/Roblox/creator-docs/blob/main/content/en-us/resources/plant-reference-project.md))
- Slime Factory Tycoon (MIT, Sept 2026) maps `src/shared` → `ReplicatedStorage.Modules`, `src/server/Bootstrap.server.luau` → ServerScriptService.Bootstrap, `src/server/Services` → ServerScriptService.Services (one `XService.luau` per system), `src/client` → StarterPlayerScripts with a single `ClientMain.client.luau`. — [default.project.json](https://github.com/DLinacre/slime-factory-tycoon/blob/67dae480587a2960554e822cdb547716736f4a9b/default.project.json)
- SkyRally (MIT code, Nov 2026) keeps a flat `src/client/` with 70+ sibling feature modules (`CarController.luau`, `Minimap.luau`, `BossFx.luau`...), plus per-map `build/<map>/map.project.json` files. — [repo tree](https://github.com/retrospec13/skyrally-public/tree/4e1a95797d6f7a207ec57c901d6961643252fec9)
- Traitor (MPL-2.0, Dec 2026) splits `serve.project.json`, `build.project.json` and a separate `sourcemap.project.json`, so live sync keeps Studio-owned geometry while full builds include assets. It also commits a root `.luaurc` with `"languageMode": "strict"` and `rokit.toml`. — [Traitor repo](https://github.com/Skekdog/Traitor/tree/af1798d8adf577623cd0dd06b52e8d8dd035a6c0)
- Rojo 7.x: a folder containing `init.luau` becomes a ModuleScript whose other files become children. `init.server.luau` makes a Script and `init.client.luau` a LocalScript. `$path` maps a filesystem path into a tree node. — [Rojo sync details](https://rojo.space/docs/v7/sync-details/); confirmed by local test (`Feature/init.luau` + `Feature/Child.luau` → ModuleScript `Feature` with child `Child`).
- Rojo 7.5–7.7 changes relevant to layout: `syncRules` (7.5.0, reset per nested project), `blockedPlaceIds` (7.5.0), `$schema` in JSON files (7.5.0), JSONC comments and trailing commas in project/meta/model files (7.6.1, 2025-11-07), `sourcemap.json` in the default `.gitignore` (7.6.1), **`rojo syncback`** plus `syncbackRules` (7.7.0, 2026-07-02), gitignore-style negation in `globIgnorePaths` (7.7.0), `init.plugin.luau` (7.7.0), `serveAllowedHosts` (7.7.0). 7.7.1 (2026-10-02) fixes Windows `\\?\` paths. — [Rojo releases](https://github.com/rojo-rbx/rojo/releases); dates from GitHub API.

### Inferences
- Recommended layout for this toolchain (synthesis of the above, not a single source):
  ```
  default.project.json      # ReplicatedStorage.Shared <- src/shared, ReplicatedStorage.Packages <- Packages
                            # ServerScriptService.Server <- src/server, StarterPlayer.StarterPlayerScripts.Client <- src/client
  src/server/init.server.luau      # the ONLY server Script; bootstraps
  src/server/Features/<Feature>/init.luau   # server half of a feature (service)
  src/client/init.client.luau      # the ONLY client LocalScript
  src/client/Features/<Feature>/init.luau   # client half (controller/UI)
  src/shared/Features/<Feature>/   # types, config, pure logic, remote schema for that feature
  src/shared/Net/ or Remotes       # remote definitions (or generated Blink/Zap output)
  tests/ (Lune unit), src/**/__tests__ or *.spec.luau (Jest-Lua)
  ```
- Feature-first folders (`Features/Inventory/{init,Logic,Types,Config}.luau`) let two agents add features with zero shared files, provided the bootstrap auto-discovers them (section 3). Flat-by-layer layouts (SkyRally style) are fine solo but every feature also edits the shared remote list, config table and bootstrap.
- Put server-only code under ServerScriptService (or ServerStorage). Code in ReplicatedStorage is downloaded by every client.
- Keep a separate `sourcemap.project.json` only if serve/build trees differ (Traitor pattern). Otherwise generate the sourcemap from `default.project.json`.

### Gaps
- I found no recent survey counting which layouts large studios use. Evidence is the Roblox reference project plus a handful of 2026 open-source games.

## 2. Single-script vs many scripts; service/controller patterns; frameworks after Knit

### Takeaway
Knit is archived (2024-07-31), and its author recommends plain ModuleScripts plus thin remote wrappers, not a successor framework. The 2025–2026 consensus is plain typed modules with a tiny hand-written lifecycle loader (single entry script per side). Use ECS (Jecs) only where the game is simulation-heavy. No Luau equivalent of Flamework has wide adoption.

### Cited Findings
- Knit's repo was archived on 2024-07-31 and its README says it is no longer maintained. ARCHIVAL.md names no replacement library because libraries "come and go". It says to use plain ModuleScripts for service structure, a shallow wrapper around RemoteEvent, UnreliableRemoteEvent and RemoteFunction for networking, and bespoke runtime checks (e.g. `assert`) on received values. The main stated reason is that Knit "can't fully benefit from types", which hurts intellisense. — [Knit ARCHIVAL.md](https://github.com/Sleitnick/Knit/blob/main/ARCHIVAL.md); archived flag and last release v1.7.0 (2024-02-04) via GitHub API.
- In a DevForum thread (Jan–Apr 2025), most replies say to drop Knit for plain ModuleScripts. Others mention Prvd 'M Wrong (typed, "not production-ready") and RbxUtil Loader/Comm. One poster notes Knit's single-script structure doesn't fit Parallel Luau. ECS and Flamework are not mentioned. — [Is the Knit framework still reliable?](https://devforum.roblox.com/t/is-the-knit-framework-still-reliable/3386821)
- Roblox docs present single vs multiple entry points as a tradeoff. A single entry point gives control over start order and lets systems pass objects by reference. Multiple scripts isolate code and allow Actors and multithreading, but run in non-deterministic order. Plant uses one Script plus one LocalScript, with "singleton" modules (no `new()`, dot-called functions, relying on require caching). — [Plant reference](https://create.roblox.com/docs/resources/plant-reference-project)
- Require caching is per side. A ModuleScript in ReplicatedStorage required from both a Script and a LocalScript runs twice and returns distinct tables. — [require() reference](https://create.roblox.com/docs/reference/engine/globals/LuaGlobals#require) (source: creator-docs LuaGlobals.yaml)
- The Slime Factory `ServiceRegistry` is a minimal locator. Bootstrap calls `registerFolder(Services)`, then `init()` on all ("Do NOT touch other services here"), then `start()` on all, and dispatches `onPlayerAdded`/`onPlayerRemoving`. Resolution happens at start, so circular references are allowed. — [ServiceRegistry.luau](https://github.com/DLinacre/slime-factory-tycoon/blob/67dae480587a2960554e822cdb547716736f4a9b/src/shared/ServiceRegistry.luau), [Bootstrap.server.luau](https://github.com/DLinacre/slime-factory-tycoon/blob/67dae480587a2960554e822cdb547716736f4a9b/src/server/Bootstrap.server.luau)
- RbxUtil `Loader` provides `LoadChildren`/`LoadDescendants` (with predicates such as `MatchesName("Service$")`) and `SpawnAll(modules, "OnStart")`, built "for single-script environments". The module was last changed 2024-06-10. — [RbxUtil loader](https://github.com/Sleitnick/RbxUtil/tree/main/modules/loader)

#### Library status (license, latest release, checked via GitHub API 2026-12-10)
| Library | Use | License | Latest release / activity | Status |
|---|---|---|---|---|
| Knit (Sleitnick/Knit) | service/controller framework | MIT | v1.7.0, 2024-02-04 | **Archived 2024-07-31. Do not use.** |
| RbxUtil (Sleitnick) – Loader, Signal, Trove, Comm | utilities | MIT | no GH releases, Wally pkgs; repo pushed 2026-11-21 | maintained |
| Jecs (Ukendio/jecs) | ECS | MIT | v1.0.15, 2026-12-02 (1.0 line; v0.11.0 in Mar 2026) | active |
| Matter (evaera/matter) | ECS | MIT | v0.7.0, 2023-12-20 | **archived** |
| Matter (matter-ecs/matter fork) | ECS | MIT | v0.8.5, 2024-12-09; last push 2024-12-31 | dormant |
| Prvd 'M Wrong | typed provider framework | MPL-2.0 | v0.1.1-alpha; last commit 2025-12-28 | alpha, low adoption |
| Blink (1Axen/blink) | networking IDL/codegen | MIT | v0.18.9, 2026-09-19 | active |
| Zap (red-blox/zap) | networking IDL/codegen | MIT | v0.6.29, 2026-06-23 | maintained |
| Vide (centau/vide) | reactive UI | MIT | 0.4.1 (tagged 2026-07-11); pushed 2026-10-26 | active |
| ProfileStore (MadStudioRoblox) | player data | Apache-2.0 | no GH releases; last commit 2025-07-31 | stable/quiet |
| Jest-Lua (jsdotlua/jest-lua) | engine tests | MIT | v3.10.0, 2024-12-23 | **no release in ~2 years** |
| Lune (lune-org/lune) | runtime/unit tests | MPL-2.0 | v0.11.2, 2026-11-30 | active |
| Rojo | sync/build | MPL-2.0 | v7.7.1, 2026-10-02 | active |
| luau-lsp | LSP/CI analysis | MIT | 1.70.1, 2026-09-27 | active |

### Inferences
- Rule for the skill: no framework dependency. Each side has one entry script that requires a feature list or discovers feature modules, calls `init()` on all, then `start()` on all (Plant/Slime/Loader pattern). Feature modules are typed tables returned directly (singletons).
- Avoid string-keyed `Registry.get("Name"): any` lookups, because they repeat Knit's untyped weakness. Prefer a direct typed `require` of the other feature's module. Use the init/start split only to order side effects, not to resolve references.
- ECS (Jecs) is an opt-in for entity-heavy simulation (many NPCs or projectiles), layered inside a feature, not a whole-game architecture mandate. Matter should not be chosen for new work.
- Flamework is roblox-ts only and out of scope. I found no pure-Luau DI framework with meaningful adoption.

### Gaps
- No quantitative adoption data (e.g. Wally download counts) for Jecs vs plain modules.
- Jest-Lua shows no release since Dec 2024. I did not confirm whether Roblox ships a newer internal fork or a successor; a separate tooling researcher should verify.

## 3. Letting features plug in so parallel agents rarely touch the same files

### Takeaway
Merge conflicts concentrate in four places: the bootstrap script, a central remotes list, a central config/constants table, and `default.project.json`. Design so that adding a feature means adding a folder: auto-discovery in the bootstrap, remotes defined per feature, config per feature, and a project file that maps whole roots, not individual features.

### Cited Findings
- The Slime Factory bootstrap header says the goal is that "Adding a new system means dropping a ModuleScript into Services/ — this file never needs to change again". The same file still hard-codes shop-prompt handling, leaderstats and per-service `Registry.get` calls, so it would still be a conflict hotspot. — [Bootstrap.server.luau](https://github.com/DLinacre/slime-factory-tycoon/blob/67dae480587a2960554e822cdb547716736f4a9b/src/server/Bootstrap.server.luau)
- That registry's `registerFolder` wraps `require` in `pcall` and only `warn`s on failure, so a broken feature module silently drops out of boot. Its `start()` pcall-wraps each phase the same way. — [ServiceRegistry.luau](https://github.com/DLinacre/slime-factory-tycoon/blob/67dae480587a2960554e822cdb547716736f4a9b/src/shared/ServiceRegistry.luau)
- Plant's UI layers "register themselves with the UIHandler", an inversion where the feature, not the central file, does the registering. — [Plant reference](https://create.roblox.com/docs/resources/plant-reference-project)
- Multiple-script entry points run in non-deterministic order. — [Plant reference](https://create.roblox.com/docs/resources/plant-reference-project)

### Inferences (concrete rules for the skill)
- **Bootstrap discovers, never lists:** iterate `script.Features:GetChildren()` (ModuleScripts, sorted by name for a deterministic order), `require` each, call optional `init(ctx)` on all, then `task.spawn` each optional `start()`. Do not `pcall` the require: a broken feature should fail loudly in Studio output. If isolation is needed, pcall `start` but `error`/report rather than `warn` silently.
- **Lifecycle contract:** `init` does no yields, no cross-feature calls and no remote firing. `start` may yield, connect events and call other features. Per-player hooks (`onPlayerAdded`, `onPlayerRemoving`) are optional exports the bootstrap fans out. Handle players already present when `start` runs (loop `Players:GetPlayers()`).
- **Remotes per feature:** each feature creates or declares its own remotes under a namespaced folder (e.g. `ReplicatedStorage.Remotes.<Feature>`), or owns its own Blink/Zap schema file, never one shared `Remotes.luau` list. If a single generated network file is unavoidable (Blink/Zap output), treat it as generated, regenerate it on merge, and never hand-edit it.
- **Config per feature:** `src/shared/Features/<F>/Config.luau`, not one global `GameConfig` table.
- **Project file:** map `src/server`, `src/client`, `src/shared` and `Packages` once. Adding a feature must not require editing `default.project.json`.
- **Shared types:** a feature exports its own types from its own module (`export type`). Avoid a single `Types.luau` that every feature appends to.
- **Cross-feature calls:** direct typed `require` of the other feature's public module. Add a signal or event module owned by the producing feature when the consumer shouldn't be coupled.
- **Wally:** `wally.toml` and `wally.lock` are shared hotspots. Adding a dependency should be its own small change, merged first.

### Gaps
- No published source measures merge-conflict rates by architecture. These rules are inferred from the hotspots seen in the cited repos.

## 4. require-by-string in Roblox: status, Rojo interaction, recommendation

### Takeaway
require-by-string is live in Studio and on live servers. `./`, `../`, `@self` (since May 2025) and `@game` (since Jan 2026) all work. **Custom aliases arrived on 2026-12-07** via a ModuleScript named `.config` in the DataModel, **not `.luaurc`**. Rojo 7.7 syncs a `.config.luau` file into exactly that ModuleScript. Lune 0.11.2 reads `.luaurc` but not `.config.luau`, and does not support `@game`. Use relative string requires inside a feature and its shared code, and choose deliberately for cross-root requires.

### Cited Findings
- Resolution rules: `./` starts at `script.Parent`, `../` at `script.Parent.Parent`, `@self/` at `script`, `@game/` at `game`, and each further component is a child (`..` is the parent). Require-by-string **does not wait**: if the ModuleScript isn't present yet, require throws. — [require() reference](https://create.roblox.com/docs/reference/engine/globals/LuaGlobals#require)
- Introduced 2025-01-22. On 2025-05-20 `@self` was enabled platform-wide and special `Init`/`init` child-module treatment was removed (Studio errors with migration advice; convert the folder into a ModuleScript). `@game` was added 2026-01-08. Absolute paths are unsupported. Strict mode reports unresolvable paths as type errors, and the script editor autocompletes paths. FAQ: `game.Loaded:Wait()` is enough when scripts aren't in Workspace; otherwise use `WaitForChild`. — [Introducing Require-by-String](https://devforum.roblox.com/t/introducing-require-by-string/3405078)
- Custom aliases (announced 2026-12-07): create a ModuleScript named `.config` in any instance, returning `{ luau = { aliases = { Shared = "./Shared", Packages = "./Packages" } } }`, resolved relative to the `.config` location. The nearest `.config` walking up wins on conflicts. `.luaurc` is "not supported inside the DataModel". Aliases are opt-in, and Studio autocompletes and type-checks them. Some community and internal tools that scan for `require(script...)` may not support them. Open, unanswered questions remain about global aliases (a `.config` parented to DataModel is lost on save) and whether `@self` can be an alias target. — [Require-by-String Aliases Now Available](https://devforum.roblox.com/t/require-by-string-aliases-now-available/5022154)
- `.config.luau` RFC (Implemented): returns `{ luau = { languagemode, lint, linterrors, typeerrors, globals, aliases } }` (lowercase keys). It runs in an isolated VM and cannot require. Having both `.luaurc` and `.config.luau` in one directory is an error. Its runtime timeout is 2 s. — [RFC: config.luau](https://rfcs.luau.org/config-luauconfig.html)
- **Local test (Rojo 7.7.0):** `src/shared/.config.luau` syncs to a ModuleScript named `.config` in both `rojo sourcemap` and `rojo build`. A `.luaurc` file is not synced as an instance.
- **Local test (Lune 0.11.2):** `.luaurc` aliases resolve, and alias names are case-insensitive (the error printed `@shared`). A `.config.luau` with the same aliases is **ignored** ("@shared is not a valid alias"). `require("@self/Child")` inside `init.luau` and `./sibling` work and match Rojo's tree. `@game/...` fails ("@game is not a valid alias").
- luau-lsp: Roblox-mode string requires are sourcemap-aware (1.65.0), built-in `@game` from the sourcemap root (1.65.0; a user `.luaurc` `@game` takes precedence), `.luaurc` aliases honoured in auto-import (1.66.0), chained aliases (1.66.1), string requires resolve in `luau-lsp analyze` with a sourcemap (1.67.0), auto-import from `init.luau` uses `@self/` (1.67.0), `@self` resolution fixes (1.70.0). No release notes mention `.config.luau`. — [luau-lsp releases](https://github.com/JohnnyMorganz/luau-lsp/releases)
- A Rojo/Roblox nuance: within `init.luau` the module *is* the folder, so `./X` means a sibling of the folder and children need `@self/X`. The Luau RFC says init files should never require a sibling. — [RFC: abstract module paths and init.luau](https://rfcs.luau.org/abstract-module-paths-and-init-dot-luau.html)

### Inferences (rules)
- **Inside a feature and inside `src/shared`:** use `require("./X")` and `require("@self/X")`. These resolve identically in Roblox (via the Rojo tree), luau-lsp and Lune, so pure modules stay Lune-testable. Instance-path requires (`require(script.Parent.X)`) cannot run in Lune, which has no `script`.
- **Cross-root requires** (client/server → ReplicatedStorage, anything → Packages): the filesystem path (`../shared`) and DataModel path differ, so relative paths break. Options:
  - (a) `require(ReplicatedStorage.Shared.X)` instance requires in entry/glue code only;
  - (b) `require("@game/ReplicatedStorage/Shared/X")`, which works in Roblox and luau-lsp but not Lune;
  - (c) the new `.config` aliases, which are 3 days old: tooling support is unverified and the placement needed for StarterPlayerScripts is unclear.

  Recommend (a) or (b) for glue code now. Keep everything Lune-tested free of cross-root requires by injecting dependencies (section 6).
- **Mixing alias systems is a trap:** `.luaurc` (Lune, luau-lsp) and `.config` (Roblox runtime) resolve against different trees. If adopting aliases, keep a `.luaurc` for tools and a synced `.config.luau` for runtime pointing at equivalent targets. They cannot live in the same directory (RFC error). Verify every alias in Studio and in Lune before relying on it.
- Never `require` by string at the top of a LocalScript for instances that replicate late. String requires don't wait. Keep client code in StarterPlayerScripts and ReplicatedStorage (both present before LocalScripts run), not Workspace.
- **Deprecated:** relying on a child named `Init`/`init` ModuleScript being implicitly required (removed 2025-05-20). With Rojo, `init.luau` becomes the folder's ModuleScript, so this is already compatible.
- Wally `Packages/` thunks use instance requires internally. That is fine and needs no change.

### Gaps
- Whether Roblox `.config` alias values may point at `@game/...` (needed for a single alias set shared by client and server roots) is undocumented.
- Whether luau-lsp 1.70.x reads `.config.luau` was not verified (not installed locally; no release note mentions it).
- Whether Selene and StyLua handle the `.config.luau` file name was not checked.

## 5. Strict typing, exported types, and luau-lsp with Rojo sourcemaps

### Takeaway
Use `--!strict` per file (or `languageMode: "strict"` in `.luaurc`), export types from the module that owns them, generate `sourcemap.json` with Rojo, and run `luau-lsp analyze --platform roblox --sourcemap sourcemap.json` in CI. The New Type Solver reached general release in Nov 2025, but places using strict mode are **opted out by default** and must set `Workspace.UseNewLuauTypeSolver = Enabled`. The luau-lsp CLI enables all non-experimental Luau FFlags by default, so CI and Studio can disagree unless pinned.

### Cited Findings
- New Type Solver general release (2025-11-20). New per-place Workspace Scripting properties: `UseNewLuauTypeSolver` and `LuauTypeCheckMode` (default mode; `--!strict` directives still override). Places with strict-mode scripts are opted out by default. The beta toggle was removed 2026-01-07. The old solver stays through 2026, and the property remains at least a year. Known issues: verbose errors, memory and performance, some over-strict "blocked type" errors, all affecting Studio editing only. — [General release: Luau's New Type Solver](https://devforum.roblox.com/t/general-release-luau%E2%80%99s-new-type-solver/4084991)
- Plant uses `strict` on every script. Its typed-class pattern duplicates the `self` shape in an `export type ClassType = typeof(setmetatable({} :: {...}, MyClass))` declaration, and it uses a `getInstance` helper that casts DataModel traversal to `any`. — [Plant reference](https://create.roblox.com/docs/resources/plant-reference-project)
- luau-lsp (needs Rojo ≥ 7.3): `rojo sourcemap --watch default.project.json --output sourcemap.json`. Settings `luau-lsp.sourcemap.{enabled,autogenerate,rojoProjectFile,includeNonScripts,sourcemapFile}`. DataModel instance types are `any` in diagnostics unless `luau-lsp.diagnostics.strictDatamodelTypes` is on. A companion Studio plugin supplies instances not in the Rojo tree. `.luaurc` configures strictness, lints and aliases. — [luau-lsp README](https://github.com/JohnnyMorganz/luau-lsp/blob/main/README.md)
- `luau-lsp analyze` flags (from source): `--sourcemap PATH`, `--definitions/--defs [@name=]PATH`, `--base-luaurc PATH`, `--platform standard|roblox`, `--settings PATH`, `--ignore GLOB`, `--no-strict-dm-types`, `--formatter`, `--annotate`, `--timetrace`, then files. Global flags: `--flag KEY=VALUE`, `--no-flags-enabled`. "All FFlags are enabled by default" in CLI analyze (every non-experimental `Luau*` flag set true), and `luau-lsp.fflags.sync` is unsupported in the CLI. — [AnalyzeCli.cpp](https://github.com/JohnnyMorganz/luau-lsp/blob/main/src/AnalyzeCli.cpp), [main.cpp](https://github.com/JohnnyMorganz/luau-lsp/blob/main/src/main.cpp)
- luau-lsp 1.70.0 respects `.server.luau`/`.client.luau` suffixes for server/client filtering ("emitted by Rojo's `emitLegacyScripts: false`"). Since 1.67.0, auto-imports know the client/server boundary. — [luau-lsp releases](https://github.com/JohnnyMorganz/luau-lsp/releases)
- Rojo 7.6.0 added `rojo sourcemap --absolute`. 7.6.0 fixed OS-specific separators, and 7.7.0 improved relative paths for Windows UNC. — [Rojo releases](https://github.com/rojo-rbx/rojo/releases)
- Static types don't validate network payloads; narrow remote data at runtime. — existing skill, citing [Luau type checking](https://luau.org/types/)

### Inferences (rules)
- Every file starts with `--!strict`. Also set `"languageMode": "strict"` in the root `.luaurc` so luau-lsp and Lune agree.
- Each module `export type`s its public shapes, and consumers use `local Inventory = require("./Inventory"); type Item = Inventory.Item`. Never redeclare another module's types.
- Type the module table explicitly (`local Service = {}` with typed functions, returned at the end). Avoid returning `any` from registries or lookups.
- CI: `rojo sourcemap default.project.json -o sourcemap.json` then `luau-lsp analyze --platform roblox --sourcemap sourcemap.json --base-luaurc .luaurc --ignore "Packages/**" src`. Pin `--flag LuauSolverV2=true` or `false` (flag name to verify against the installed version's `--show-flags`) to match the place's `UseNewLuauTypeSolver` setting. Commit `.luaurc`, not `sourcemap.json` (Rojo now gitignores it by default).
- Wally packages: run `wally-package-types` (installed locally via rokit) after `wally install` so luau-lsp sees package types through the thunks. This needs the sourcemap first.
- Add the `getInstance`-style typed helper (or `:FindFirstChild` + `assert` + `:IsA` narrowing) for DataModel lookups instead of sprinkling `:: any`.

### Gaps
- The exact FFlag name controlling the new solver in luau-lsp 1.70.x (`LuauSolverV2` assumed from memory) was not verified against `--show-flags`.
- Whether `luau-lsp analyze --platform roblox` auto-loads Roblox definitions or needs a downloaded `globalTypes.d.luau` via `--definitions` was not confirmed. The README says the VS Code extension preloads them; check the CLI.

## 6. Keeping game logic testable (pure modules vs Instance code)

### Takeaway
Split each feature into a pure core (no `game`, `script`, `Instance`, `task.wait`, DataStore; dependencies passed in as plain tables or functions; only relative string requires) that Lune unit-tests, and a thin adapter (the service/controller) that touches Instances, remotes and DataStores, tested with Jest-Lua in the engine or by Studio playtests.

### Cited Findings
- Roblox guidance in the existing skill: "Separate domain logic such as phase transitions, prices, and eligibility from service calls... Pass clocks or randomness as inputs." Use a fake or in-memory store for local logic tests. — `C:/Users/PC/.claude/skills/roblox-development/references/programming.md` (citing [Data stores](https://create.roblox.com/docs/cloud-services/data-stores))
- SkyRally's offline tests cover deterministic logic and reserve rendering and replication for Studio. — [field_spec.luau](https://github.com/retrospec13/skyrally-public/blob/4e1a95797d6f7a207ec57c901d6961643252fec9/tools/tests/field_spec.luau)
- Halo & Horns uses a small command bus with a testable boundary between checking and handling an intent, and its CI runs static and headless checks. — [CommandBus.lua](https://github.com/sploithunter/HaloAndHorns/blob/2bb20c925ef15faa3de9cfcfb6f879ca8ddcc976/src/Shared/API/CommandBus.lua), [ci.yml](https://github.com/sploithunter/HaloAndHorns/blob/2bb20c925ef15faa3de9cfcfb6f879ca8ddcc976/.github/workflows/ci.yml)
- Lune resolves `./`, `@self` and `.luaurc` aliases, and treats a directory with `init.luau` as a module. — [Lune book: modules](https://lune-org.github.io/docs/the-book/7-modules); local test confirms with Lune 0.11.2. Lune has no `script` global and no `@game` (local test).
- Knit's author recommends bespoke runtime checks such as `assert` on remote input. — [Knit ARCHIVAL.md](https://github.com/Sleitnick/Knit/blob/main/ARCHIVAL.md)

### Inferences (rules)
- Per feature: `Logic.luau` (pure: state in → state out, or a small object built by `Logic.new(deps)`), `Types.luau`/exports, `Config.luau` (pure data), and `init.luau` (adapter: wires remotes, Players events, DataStore and the clock into Logic).
- Pure modules may require only other pure modules, via `./` or `@self`. A pure module that requires `ReplicatedStorage` or uses `game:GetService` is a bug, because Lune cannot load it. A grep-able rule for CI: no `game`, `script`, `workspace`, `Instance.new` or `task.` in `**/Logic*.luau` or `src/shared/**/Pure/**`.
- Inject time (`now: () -> number`), randomness (`Random.new(seed)` or a `rng` function) and persistence (`{ get, set, update }` interface with an in-memory fake) as parameters.
- Remote validation functions (shape and bounds checks) are pure and belong in the Lune-tested core. The adapter calls them before touching state.
- Jest-Lua is for adapter and integration tests that need real Instances. It runs in Studio or `run-in-roblox`-style harnesses, not Lune. Note its stale release cadence (section 2).

### Gaps
- I did not evaluate Lune's `@lune/roblox` (`roblox` library) as a way to unit-test Instance code headlessly. Another researcher covering testing should.

## 7. What the existing `roblox-development` skill covers, misses, or gets wrong

### Takeaway
The existing skill is a sound general playbook (authority, validation, persistence, Studio testing) dated 2026-12-03, but it has no architecture rules: no layout, no bootstrap/lifecycle, no Knit status, no require-by-string, no luau-lsp/sourcemap, and no type-solver toggle. Nothing in it is plainly wrong. A few points need sharpening.

### Cited Findings
- SKILL.md points to `references/programming.md`, `studio.md` and `field-notes.md`. programming.md says "Use `--!strict` where consistent with the project" and "Keep initialization explicit when order matters... Use plain functions and existing modules when sufficient". It doesn't mention require-by-string, aliases, `.luaurc`, sourcemaps or the New Type Solver. — `C:/Users/PC/.claude/skills/roblox-development/` (read 2026-12-10)
- field-notes.md praises Slime Factory's validation and economy modules but doesn't flag its registry's silent `pcall`+`warn` on require failure or its `any`-typed `Registry.get`. — [ServiceRegistry.luau](https://github.com/DLinacre/slime-factory-tycoon/blob/67dae480587a2960554e822cdb547716736f4a9b/src/shared/ServiceRegistry.luau)
- programming.md's ModuleScript note ("results are cached per Luau environment") is correct and matches the docs (client and server each run a shared module once). — [require() reference](https://create.roblox.com/docs/reference/engine/globals/LuaGlobals#require)

### Inferences
- Add to the new skill (not covered in the old one):
  - the layout and single-entry bootstrap with auto-discovery;
  - the init/start lifecycle contract;
  - per-feature remotes and config;
  - the require-by-string rules and cross-root caveat;
  - `.config` vs `.luaurc`;
  - the strict-mode opt-out from the new solver (`UseNewLuauTypeSolver`);
  - the luau-lsp CI command;
  - `wally-package-types`;
  - pure-core / adapter split for Lune;
  - "Knit archived, Matter archived/dormant, do not add".
- Sharpen in the old skill:
  - "Use `--!strict` where consistent" should name the solver toggle, because strict places are opted out by default;
  - the Slime Factory citation should carry a warning about silent registry failures;
  - field-notes should mention that Jest-Lua's last release was 2024-12-23.

### Gaps
- I did not audit `studio.md` claims (Script Sync, testing APIs) against current docs. They fall outside the architecture scope.
