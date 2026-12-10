# Automated testing for Roblox games (state as of 2026-12-10)

Scope: pure Luau + Rojo 7.7 + Wally + Selene + StyLua + Lune 0.11.2 + Jest, on Windows 11 with Studio installed. Repo facts (license, archived flag, release dates) were read from the GitHub API on 2026-12-10.

Short answer for the skill:
- **Tier 1, pure logic:** use Lune 0.11.2 to run zero-dependency modules that use string requires. It is fast, runs in any CI, and needs no Roblox.
- **Tier 2, engine tests:** use **Jest Roblox (`roblox/jest` 3.21.0, Roblox's official repo, not `jsdotlua/jest-lua`)**.
  - Run it headless on the Windows dev box with **`jest-roblox --backend studio-cli`** (community CLI). It starts a hidden Studio and needs no API key.
  - Run it in CI through **Open Cloud Luau Execution**, using `rocale-cli` (official) or `jest-roblox --backend open-cloud`.
- **Tier 3, human playtest:** feel, multi-client replication, and devices.
- **What changed in 2025–2026:** Jest Roblox went public and onto Wally, the Studio MCP became built-in, `rocale-cli` was released, and `jsdotlua/jest-lua`, TestEZ, `run-in-roblox` and the standalone Rust MCP server are all stale or archived.

## Lune for unit tests of pure Luau modules

### Takeaway
Lune 0.11.2 (MPL-2.0, released 2026-11-30) can run any Luau module that never touches `game`, `script`, Instances or Roblox globals, and that loads other code with string requires (`./`, `../`, `@self`, `.luaurc` aliases). It cannot run Wally packages or `script.Parent`-style requires. `@lune/roblox` reads and writes place and model files and gives you datatypes and Instance trees, but it does not run scripts. No Jest port runs on Lune, so use a 30-line custom runner or `frktest`.

### Cited Findings
- Lune: MPL-2.0, not archived, latest release v0.11.2 on 2026-11-30 (v0.11.1 on 2026-10-21, v0.11.0 on 2026-10-11). — [lune-org/lune releases](https://github.com/lune-org/lune/releases)
- What changed in 0.11.x:
  - 0.11.0: one breaking change, `net.serve` handle `stop` is now a method (`handle:stop()`). Lune moved to mlua 0.12, Luau 0.740 and rbx-dom 0.741.
  - 0.11.1: fixes the HTTPS certificate vulnerability RUSTSEC-2026-0382. Upgrade if you use `net.request`.
  - 0.11.2: moves to Luau 0.748, adds experimental migrated-property support (for example `MeshId` to `MeshContent`), and fixes many datatype bugs (CFrame.lookAt, BrickColor, Vector3int16 wraparound). — [Lune CHANGELOG](https://github.com/lune-org/lune/blob/main/CHANGELOG.md)
- 0.10.5 (2026-07-02) added `QueryDescendants`, plus `registerClass`/`registerService`/`implementMethod`, so you can stub services that the reflection database does not know. It also refactored `@lune/roblox` to support multiple independent DOMs. — [Lune CHANGELOG](https://github.com/lune-org/lune/blob/main/CHANGELOG.md)
- `@lune/roblox` is described as a "Built-in library for manipulating Roblox place & model files". It provides `deserializePlace`, reading and writing files, `getAuthCookie` (from `ROBLOSECURITY` or the Studio cookie store on Windows and macOS), and `studioApplicationPath()`. — [lune-std-roblox types.d.luau](https://github.com/lune-org/lune/blob/main/crates/lune-std-roblox/types.d.luau)
- How require resolves in Lune:
  - `./` and `../` resolve relative to the requiring file. Paths are case-sensitive and use `/`.
  - Lookup order is `x.luau`, `x.lua`, `x/init.luau`, `x/init.lua`.
  - Inside an `init.luau`, `require("@self/child")` loads a child.
  - `.luaurc` `aliases` are found by searching upward from the script, and subfolders can override them.
  - Custom aliases cannot shadow `@lune/*`.
  - Modules are cached. — [Lune book: Modules](https://lune-org.github.io/docs/the-book/7-modules)
- `lune run name` searches for `name.luau` in the current dir, `./lune`, `./.lune`, `~/lune` and `~/.lune`. An absolute path skips the search. — [Lune CLI usage](https://lune-org.github.io/docs/getting-started/2-command-line-usage)
- `@lune/process` exposes `process.args: {string}` and `process.exit(code)`. Exit code 0 means success; any other value is an error. — [lune-std-process types.d.luau](https://github.com/lune-org/lune/blob/main/crates/lune-std-process/types.d.luau)
- Jest Lua "can currently only run inside of Roblox". Running it on Lune is an open help-wanted item (issue #2). — [jsdotlua/jest-lua README](https://github.com/jsdotlua/jest-lua)
- frktest is "a basic unit test framework for Lune": assertions, table diffs and a console reporter, with no CLI or discovery (you write an entry file and run it with `lune run`). MIT, latest release 0.0.4 on 2025-09-08, 14 stars, and the author says it is mainly for personal projects. — [frktest on pesde](https://lukadev-pesde.pages.dev/packages/itsfrank/frktest); GitHub API (itsfrank/frktest)
- Lute (luau-lang/lute, MIT, nightly releases, latest 2026-12-10) is a separate Luau runtime with a built-in `lute test` runner. Jest Roblox's own build scripts and jest-roblox-cli's Luau configs use it. — [Lute: writing tests](https://lute.luau.org/guide/writing-tests/); [jest-roblox foreman.toml](https://github.com/Roblox/jest-roblox/blob/master/foreman.toml)
- The Roblox engine supports require-by-string, which "make[s] your code compatible with Luau code written for other runtimes". Relative paths must start with `./` or `../`. Release 647 listed preliminary support as live. One bug report covers client-side resolution (since fixed). — [DevForum: Introducing Require-by-String](https://devforum.roblox.com/t/introducing-require-by-string/3405078); [Release notes 647](https://create.roblox.com/docs/release-notes/release-notes-647); [client-side bug](https://devforum.roblox.com/t/require-by-string-does-not-work-on-the-client-side/3574459)
- Jest Roblox 3.21.0: in-test string requires resolve through `ScriptService:ResolveModulePath` "so every path native `require` understands (including `.config` aliases) also works under Jest". — [jest-roblox CHANGELOG](https://github.com/Roblox/jest-roblox/blob/master/CHANGELOG.md)
- Real-project evidence: Halo & Horns' CI runs "architecture guard → selene → stylua --check → rojo build → lune headless tests". Its Studio tier runs locally because "run-in-roblox is unreliable on CI". — [HaloAndHorns ci.yml](https://github.com/sploithunter/HaloAndHorns/blob/2bb20c925ef15faa3de9cfcfb6f879ca8ddcc976/.github/workflows/ci.yml)

### Inferences
- **Code rule for the skill.** A module meant for Lune tests may require only other pure modules, by relative string path. It must not use `game:GetService` at module top level; pass services in instead. It must not require Wally packages, because Wally link files use Instance requires.
  - Rojo maps files to ModuleScripts with the same relative layout, so `require("./Pricing")` works in both Lune and the engine.
  - Verify the alias (`@`) behaviour in your Studio build before relying on it outside Jest.
- **Minimal runner (no dependency).** Put the runner at `.lune/test.luau` and run it with `lune run test`. It discovers `src/**/*.spec.luau` files using `@lune/fs`.
  - Each spec returns a table `{ [testName] = function }`.
  - The runner `pcall`s each function, prints PASS or FAIL with the error, and calls `process.exit(1)` if anything failed.
  - Use `require` with a path built relative to the runner, such as `"../" .. path`.
  - This is about 30 lines and avoids depending on a 14-star single-author framework. Pick frktest only if you want diffs for free.
- Keep Lune specs separate from Jest specs: use different suffixes or folders (for example `*.lune.spec.luau` for Lune and `__tests__/*.spec.luau` for Jest), so that neither runner tries to load the other's files.
- `@lune/roblox` is useful in tests to check a *built* place (`rojo build -o build.rbxl`, then assert that remotes or folders exist and that tags and attributes are present). It cannot run gameplay scripts.

### Gaps
- No official Creator Hub page was found that states the engine's `.luaurc`/`.config.luau` alias and `@self` support for require-by-string. Only DevForum and the Jest changelog cover it. Verify in Studio before relying on aliases.
- I found no maintained, widely used Lune test framework beyond frktest. "lest" and similar names gave no results.

## Jest Roblox / Jest-Lua: version, packages, config, layout, bootstrap

### Takeaway
**Use the official `Roblox/jest-roblox`.** Its Wally packages are `roblox/jest` and `roblox/jest-globals`, at 3.21.0 on Wally as of 2026-11. It is MIT and actively maintained (commits on 2026-12-08). The community fork `jsdotlua/jest-lua` (`jsdotlua/jest@3.10.0`) has had no release since 2024-12-23 and should be treated as superseded.

Spec files are `*.spec.luau` under `__tests__/`. `jest.config.luau` returns `{ testMatch = { "**/*.spec" } }`. Tests start from an entry script that calls `Jest.runCLI(root, opts, {projects})`.

### Cited Findings
- `Roblox/jest-roblox`: MIT, not archived, created 2024-01-09, last pushed 2026-12-08. The README says: "Jest Roblox can run within Roblox itself, including via Roblox's OCALE (Open Cloud API for Luau Execution) for testing on CI systems." It is also on the Creator Store (asset 16031830738). — [Roblox/jest-roblox](https://github.com/Roblox/jest-roblox)
- Wally index versions for `roblox/jest` are 3.20.0, 3.20.1 and 3.21.0. `jsdotlua/jest` tops out at 3.10.0. — [wally-index roblox/jest](https://github.com/UpliftGames/wally-index/blob/main/roblox/jest); [wally-index jsdotlua/jest](https://github.com/UpliftGames/wally-index/blob/main/jsdotlua/jest)
- Changelog highlights:

  | Version | Date | Change |
  |---|---|---|
  | 3.21.0 | 2026-11-09 | Published to LPM; string requires go through `ScriptService:ResolveModulePath`; memory fix |
  | 3.20.0 | 2026-07-30 | First Wally release under `roblox/*`, 34 packages |
  | 3.19.0 | 2026-06-18 | `jest.retryTimes` |
  | 3.18.0 | 2026-06-16 | Removed LuauPolyfill dependency |
  | 3.16.0 | 2026-04-09 | `stackDepth` |
  | 3.15.0 | 2026-03-24 | Uses `rocale-cli` for OCALE tests; require-by-string supported, with `@std`/`@rbx` passthrough |
  | 3.14.0 | 2026-01-28 | CI runs in OCALE |
  | 3.13.0 | 2025-04-10 | Custom reporters and a GitHub Actions reporter |

  — [jest-roblox CHANGELOG](https://github.com/Roblox/jest-roblox/blob/master/CHANGELOG.md)
- Getting Started (official):
  - `wally.toml` `[dev-dependencies]` entries are `Jest = "roblox/jest@^3.21.0"` and `JestGlobals = "roblox/jest-globals@^3.21.0"`.
  - In the Rojo tree, `Packages` maps to `Packages`, with a `Project` folder mapped to `src`.
  - The entry `spec.lua` runs `runCLI(Packages.Project, {verbose=false, ci=false}, {Packages.Project}):awaitStatus()`. It calls `error(result)` if the run was rejected and `error("Tests failed")` if `not result.results.success`.
  - `src/jest.config.lua` returns `{ testMatch = { "**/*.spec" } }`.
  - Tests live in `src/__tests__/sum.spec.lua`.
  - "Any functionality needed _must_ be explicitly required from `JestGlobals`."

  — [GettingStarted.md](https://github.com/Roblox/jest-roblox/blob/master/docs/docs/GettingStarted.md)
- Roblox's own runner (`scripts/lib/testRunner.luau`):
  - Sets `_G.__DEV__ = true` (needed only for React).
  - Calls `runCLI(Packages, {verbose, ci, updateSnapshot, testPathPattern, testNamePattern, reporters = {"default","github-actions"}}, {Packages})`.
  - Exits through `ProcessService:ExitAsync(0/1)` when `ProcessService` exists, and otherwise calls `error("Tests failed")`.
  - Their CI ignores dependency tests with `testPathIgnorePatterns = { "/_Index/" }`.

  — [testRunner.luau](https://github.com/Roblox/jest-roblox/blob/master/scripts/lib/testRunner.luau); [.lute/test.luau](https://github.com/Roblox/jest-roblox/blob/master/.lute/test.luau)
- Roblox's internal local runner (`robloxdev-cli`/`roblox-cli`, not public) uses `--load.asRobloxScript --fastFlags.overrides EnableLoadModule=true --headlessRenderer=true --virtualInput=true`. This shows that Jest needs `debug.loadmodule` (FFlag `EnableLoadModule`) for its best mode, with a loadstring fallback. — [.lute/test.luau](https://github.com/Roblox/jest-roblox/blob/master/.lute/test.luau); [GettingStarted.md (Internal section)](https://github.com/Roblox/jest-roblox/blob/master/docs/docs/GettingStarted.md)
- The jsdotlua fork's docs still say to set `"FFlagEnableLoadModule": true` in `ClientAppSettings.json` and run `run-in-roblox --place test-place.rbxl --script scripts/run-tests.lua`. Its packages are `jsdotlua/jest@3.10.0` and `jsdotlua/jest-globals@3.10.0`. — [jest-lua docs](https://jsdotlua.github.io/jest-lua/)
- `jsdotlua/jest-lua`: MIT, last release v3.10.0 on 2024-12-23, last commit 2024-12-23. — GitHub API; [jsdotlua/jest-lua](https://github.com/jsdotlua/jest-lua)
- Jest Roblox docs cover these topics: CLI options, Configuration, Deviations, Expect, Globals, GlobalMocks, MockFunctions, TimerMocks (fake timers), Snapshot, TestFiltering and TestingAsyncCode. — [jest-roblox docs tree](https://github.com/Roblox/jest-roblox/tree/master/docs/docs); [docs site](https://roblox.github.io/jest-roblox/)

### Inferences
- **Recommended layout for a Rojo game:**
  - Specs sit next to their code: `src/server/Shop/__tests__/Pricing.spec.luau` tests `src/server/Shop/Pricing.luau`.
  - Add a `jest.config.luau` at each test root. Rojo turns it into a ModuleScript named `jest.config`.
  - `testMatch` is `"**/*.spec"` because Rojo strips the `.luau` extension from instance names.
  - Add `testPathIgnorePatterns = {"/_Index/"}`.
- Use a separate `test.project.json` that mounts `DevPackages` (or `Packages` with dev deps) at `ReplicatedStorage.DevPackages`, plus the game tree and a `TestRunner` script. This keeps Jest out of the shipped place.
- The entry script must **`error()` on failure** (not only call `ProcessService`), because Open Cloud tasks have no `ProcessService` exit path. `rocale-cli` turns a FAILED task into exit code 1.
- Pin an exact version in Wally (`=3.21.0`), as Roblox's own README does (`@=3.20.0`).

### Gaps
- I did not find whether `EnableLoadModule` is needed or available in the studio-cli and Open Cloud paths. Jest falls back to loadstring. Roblox's demo sets `ServerScriptService.LoadStringEnabled = true` in its project file, so copy that into the test project.
- I did not verify `jest.config.luau` (`.luau` extension) versus `jest.config.lua` discovery inside the engine. Both become a ModuleScript named `jest.config` under Rojo, so it should not matter.

## Running Jest headlessly from a command line (the key decision)

### Takeaway
**On Windows with Studio installed, recommend `jest-roblox-cli` (`@isentinel/jest-roblox`, MIT, v0.4.12 released 2026-11-06, active) with `--backend studio-cli`.** It builds the place with Rojo, starts an *isolated hidden Studio*, runs Jest, quits Studio, and returns exit code 0, 1, 2 or 3. It needs no API key and leaves Studio windows you already have open alone.

**For GitHub Actions (Linux, no Studio), use the Open Cloud Luau Execution API.** Run it through the same CLI (`--backend open-cloud`) or through Roblox's official `rocale-cli` (MIT, v0.1.3, 2026-04-13). Point it at a **dedicated private test place**.

**Do not use `run-in-roblox`.** Its last release was in 2020, and it injects a plugin into every Studio on the machine.

The Studio MCP is for agent-driven exploratory checks, not for check scripts.

### Cited Findings

**(a) run-in-roblox: effectively unmaintained**
- `rojo-rbx/run-in-roblox`: MIT, not archived, but its only release is v0.3.0 (2020-07-20) and its last commit is 2020-07-20. Open issues include a Studio startup timeout (#21), the default port not working (#27), a panic when the local Plugins folder is missing (#33), and no way to set fast flags (#29). — GitHub API; [issues](https://github.com/rojo-rbx/run-in-roblox/issues)
- Community PRs on forks (0.4.x) document unfixed problems:
  - The injected plugin lands in the shared `Plugins` folder, so "Roblox loads every plugin ... into **every** Studio on the machine". An already-open Studio also runs the test script and can freeze (#34, unmerged, 2026-09).
  - Hiding the Studio window and cleaning up the process did not work (#35, unmerged).

  — [PR #34](https://github.com/rojo-rbx/run-in-roblox/pull/34); [PR #35](https://github.com/rojo-rbx/run-in-roblox/pull/35)

**(b) Open Cloud Luau Execution API (OCALE): official and documented (doc updated 2026-12-10)**
- Endpoints (base `https://apis.roblox.com`):
  - Create a task: `POST /cloud/v2/universes/{u}/places/{p}/luau-execution-session-tasks`, or the same under `/versions/{v}/`.
  - Poll: `GET .../versions/{v}/luau-execution-sessions/{s}/tasks/{t}`.
  - Logs: `GET .../tasks/{t}/logs` (`view=FLAT|STRUCTURED`, `maxPageSize` up to 10000).
  - Binary inputs: `POST /cloud/v2/universes/{u}/luau-execution-session-task-binary-inputs`.

  — [Luau Execution docs](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)
- Scopes: `universe.place.luau-execution-session:write` to create, and `:read` or `:write` to get a task or its logs. Uploading the place also needs `universe-places:write` (the Place Publishing API). — [Luau Execution docs](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md); [rocale-cli README](https://github.com/Roblox/rocale-cli); [jest-roblox-cli backends](https://github.com/christopher-buss/jest-roblox-cli/blob/main/skills/jest-roblox-cli/references/backends.md)
- Limits:
  - Rate limits are per API key owner: create a task 5/min, create a binary input 5/min, get a task 200/min, get logs 45/min. On a 429, back off starting at 1 s.
  - A task runs for at most 5 min.
  - The script can be up to 4 MB, and return values up to 4 MB as JSON.
  - At most 10 tasks can be incomplete per place.
  - Logs keep up to 450 KB, and task info is kept for 24 h.
  - Binary input can be up to 100 MiB and lasts 15 min.

  — [Luau Execution docs](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)
- Behaviour inside a task:
  - Each task starts a fresh server that loads the place.
  - **Physics does not run.**
  - **Server and local scripts do not auto-run.**
  - DataModel changes are not persisted.
  - Engine APIs that touch cloud data (DataStores) *do* work, and the docs advise caution.
  - Instances come back as null.

  — [Luau Execution docs](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md); [DevForum beta thread](https://devforum.roblox.com/t/beta-open-cloud-engine-api-for-executing-luau/3172185)
- Unpublished place: the API needs an existing universe and place ID, created on the Creator Dashboard. A local `.rbxl` is uploaded as a **Saved** version (`POST https://apis.roblox.com/universes/v1/{u}/places/{p}/versions?versionType=Saved`), not a Published one, and then run. — [rocale-cli ocaleSdk.luau](https://github.com/Roblox/rocale-cli/blob/main/src/core/ocaleSdk.luau); [place-ci-cd-demo upload_and_run_task.py](https://github.com/Roblox/place-ci-cd-demo/blob/main/scripts/python/upload_and_run_task.py)
- `Roblox/rocale-cli` ("building, uploading, and running Roblox projects in OCALE"):
  - Created 2025-11-06. Releases are v0.1.0 (2025-11-12) through v0.1.3 (2026-04-13), with Windows, Linux and macOS zips. MIT. Last push 2026-05-14.
  - Usage: `rocale-cli run -u <universeId> -p <placeId> [--apiKey | ROBLOX_API_KEY] --load.project default.project.json | --load.place x.rbxl | --load.version N --script entry.luau [--timeout 300 --pollInterval 2 --lua.globals k=v --binaryOutput f -v]`.
  - It prints the task logs and exits non-zero if the task FAILED or was CANCELLED.

  — [rocale-cli README](https://github.com/Roblox/rocale-cli); [run.luau](https://github.com/Roblox/rocale-cli/blob/main/src/commands/run.luau)
- Roblox runs Jest's own public CI in OCALE (`.github/workflows/ocale.yml`). It uses `lute run test ocale`, which calls `rocale-cli run --script scripts/run-tests.luau --universeId $ROBLOX_UNIVERSE_ID --placeId $ROBLOX_PLACE_ID --load.project default.project.json --verbose`. It sets `ROBLOX_API_KEY` as a secret, a concurrency group, and `timeout-minutes: 5`. — [ocale.yml](https://github.com/Roblox/jest-roblox/blob/master/.github/workflows/ocale.yml); [.lute/test.luau](https://github.com/Roblox/jest-roblox/blob/master/.lute/test.luau)
- `Roblox/place-ci-cd-demo` (Rojo → upload → OCALE) is **archived** (MIT, last push 2024-09). Its claim of "two concurrent request per universe" is outdated; the current docs say 10 incomplete tasks per place. — GitHub API; [place-ci-cd-demo README](https://github.com/Roblox/place-ci-cd-demo)
- Cost: the Luau Execution docs do not mention pricing. — [Luau Execution docs](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)

**(c) jest-roblox-cli (christopher-buss): best local option, also supports Open Cloud**
- `@isentinel/jest-roblox`:
  - Runs "roblox-ts and pure Luau tests" on three backends: `studio-cli` ("Starts a hidden Studio, runs the tests, and closes it"), `open-cloud`, and `studio` (attaches to an open Studio through a plugin over WebSocket port 3001).
  - `auto` (the default) picks `studio-cli` when it finds Studio. Discovery works on Windows and macOS. It never falls back to Open Cloud after a failure.
  - It also offers coverage, `--changed`/`related` partial runs, `--formatters agent|json|github-actions`, `--gameOutput file`, and writes `.jest-roblox/last-run.log`.

  — [jest-roblox-cli README](https://github.com/christopher-buss/jest-roblox-cli); [backends.md](https://github.com/christopher-buss/jest-roblox-cli/blob/main/skills/jest-roblox-cli/references/backends.md)
- How `studio-cli` works:
  - It "builds its own place, launches an isolated hidden Studio, runs the tests, and quits. No API key, no upload, no plugin to install ... Studio windows already open stay untouched."
  - It runs serially. `--headed` shows the window so you can debug a hang.
  - `JEST_ROBLOX_STUDIO_BOOT_TIMEOUT` (ms) sets the launch timeout, and `pluginsDirectory`/`JEST_ROBLOX_PLUGINS_DIR` handle a non-default plugins folder.
  - It needs Studio installed and **logged in**, and `rojo` on PATH. — [backends.md](https://github.com/christopher-buss/jest-roblox-cli/blob/main/skills/jest-roblox-cli/references/backends.md)
- How `open-cloud` works:
  - It reads the env vars `ROBLOX_OPEN_CLOUD_API_KEY`, `ROBLOX_UNIVERSE_ID` and `ROBLOX_PLACE_ID` (a `JEST_` prefix overrides them).
  - It caches uploads by place bytes, and runs a boot probe before the tests.
  - On a quota 429 it locks out further creates until the unlock time and exits 3. It never retries a create, "because a create refused by the limit locks every key and place the account owns". — [backends.md](https://github.com/christopher-buss/jest-roblox-cli/blob/main/skills/jest-roblox-cli/references/backends.md)
- Exit codes: 0 means passed. 1 means a test failed, a project timed out, or coverage is below threshold. 2 means a config, place or backend error (including "Pre-flight validation failed:"). 3 means a Roblox infrastructure error. — [README](https://github.com/christopher-buss/jest-roblox-cli)
- Install:
  - `npm i -D @isentinel/jest-roblox` (needs Node 26 or later), or the standalone binary: `rokit add christopher-buss/jest-roblox-cli` or `mise use github:christopher-buss/jest-roblox-cli`. The binary cannot load `.ts` configs.
  - Jest Roblox must be in the Rojo tree. The CLI looks for it in `ReplicatedStorage`; set `jestPath` otherwise.
  - A `jest.config.luau` of literal values is read without lute. Code in the config needs lute 1.x.
  - The CLI ships an agent skill in `skills/jest-roblox-cli`. — [README](https://github.com/christopher-buss/jest-roblox-cli); [luau.md](https://github.com/christopher-buss/jest-roblox-cli/blob/main/skills/jest-roblox-cli/references/luau.md)
- Release v0.4.12 (2026-11-06) ships `jest-roblox-windows-x64.tar.xz` and `JestRobloxRunner.rbxm`. Last push 2026-12-10. MIT. 35 stars, single maintainer. — GitHub API; [releases](https://github.com/christopher-buss/jest-roblox-cli/releases)

**(d) Studio MCP (built-in): for agents, not check scripts**
- The built-in Studio MCP tools include:
  - `execute_luau` (with `datamodel_type` Edit, Client or Server)
  - `start_stop_play`, `get_studio_state`, `get_console_output`
  - `list_roblox_studios` (to pick a `studio_id`)
  - input simulation, `screen_capture`, and `open_place`/`save_place`
- Claude Code and Codex CLI are in Studio's Quick connect list. Manual setup on Windows is `cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`.
- Studio must be running, and the page mentions no headless mode. — [Studio MCP docs](https://create.roblox.com/docs/studio/mcp)
- `Roblox/studio-rust-mcp-server` was **archived** on 2026-04-03 with an "END" release: "We've shifted ongoing engineering investment to the built-in MCP Server included with Roblox Studio". — [END release](https://github.com/Roblox/studio-rust-mcp-server/releases/tag/END)

**(e) Other options found**
- `thegamerbay/roblox-luau-execution-action` v1.0.0 (2026-03-13, MIT, 2 stars) is a generic composite action that uploads an rbxl and runs a test script through OCALE. — [GitHub](https://github.com/thegamerbay/roblox-luau-execution-action); [marketplace news](https://devops-actions.github.io/github-actions-marketplace-news/blog/2026/03/13/roblox-luau-execution-via-open-cloud)
- `revvy02/jest-rodeo` v0.0.2 (2025-11-24) has no license and 1 star. Do not use it. — GitHub API; [jest-rodeo](https://gh.r-mj.com/revvy02/jest-rodeo)

### Inferences
- **Decision: two commands, one entry script.**
  - Local (agent check script on Windows): `jest-roblox --backend studio-cli --formatters agent`. Studio must be logged in once. Use `--headed` to debug.
  - CI: `jest-roblox --backend open-cloud --formatters github-actions` with secrets set. Equivalent official fallback: `rocale-cli run -u $env:ROBLOX_UNIVERSE_ID -p $env:ROBLOX_PLACE_ID --load.project test.project.json --script tests/run.server.luau -v`.
  - Keep the entry script compatible with both: it should `error()` on failure.
- **Why not OCALE locally?** It is limited to 5 creates per minute per account. A refused create can lock every key the account owns (per jest-roblox-cli). It needs a network round trip and an upload. Because DataStore calls in a task hit that universe's real stores, the test place must be its **own private experience**, never the production universe.
- **Risk:** jest-roblox-cli is a single-maintainer 0.x tool. If it breaks, fall back to `rocale-cli` (official, but 0.1.x and quiet since 2026-05). Locally, fall back to running the Jest entry script through the Studio MCP `execute_luau` (agent-only).
- Suggested toolchain pins (`rokit.toml`):

  | Tool | Pin |
  |---|---|
  | `rojo` | `rojo-rbx/rojo@7.7.1` |
  | `wally` | `UpliftGames/wally@0.3.2` (0.4.0 is still alpha) |
  | `selene` | `Kampfkarren/selene@0.33.0` |
  | `stylua` | `JohnnyMorganz/StyLua@2.6.0` |
  | `lune` | `lune-org/lune@0.11.2` |
  | `rocale-cli` | `Roblox/rocale-cli@0.1.3` |
  | `jest-roblox` | `christopher-buss/jest-roblox-cli@0.4.12` |

  Versions were taken from the GitHub releases API on 2026-12-10.
- **Example `check.ps1` (Windows):**
  ```powershell
  wally install
  selene src
  stylua --check src
  rojo build default.project.json -o build/game.rbxl
  lune run test
  jest-roblox --backend studio-cli
  ```
  - Stop at the first non-zero exit code.
  - Each step must print progress (Jest prints per-suite lines, and the Lune runner should print "n/total").

### Gaps
- I found no official statement on OCALE cost or quota beyond the rate limits. Pricing is not mentioned, and the API appears free (no billing in the docs). Not confirmed.
- I did not hands-on verify that `studio-cli` works with the current Windows Studio build. The evidence is the maintainer's README and an active release cadence only.
- I did not find whether OCALE tasks can use `HttpService`; the docs do not mention it.

## Other frameworks and licenses

### Takeaway
TestEZ is archived, so use Jest Roblox. Licenses:

| Tool | License |
|---|---|
| Jest Roblox | MIT |
| jest-lua | MIT |
| TestEZ | Apache-2.0 |
| Lune | MPL-2.0 |
| frktest | MIT |
| lute | MIT |
| rocale-cli | MIT |
| jest-roblox-cli | MIT |
| run-in-roblox | MIT |
| Rojo, Selene, StyLua, Wally | MPL-2.0 |
| rokit | MIT |
| setup-rokit action | MIT |

### Cited Findings
- `Roblox/testez`: Apache-2.0, **archived**, last release v0.4.2 on 2022-01-05. — GitHub API; [Roblox/testez](https://github.com/Roblox/testez)
- Maintenance status, from GitHub releases on 2026-12-10:

  | Tool | License | Latest release | Notes |
  |---|---|---|---|
  | Rojo | MPL-2.0 | v7.7.1 (2026-10-02) | v7.7.0 on 2026-07-02 |
  | Selene | MPL-2.0 | 0.33.0 (2026-11-30) | |
  | StyLua | MPL-2.0 | v2.6.0 (2026-10-10) | |
  | Wally | MPL-2.0 | stable v0.3.2 (2023-06-05) | v0.4.0-alpha.1 on 2026-10-12 |
  | rokit | MIT | v1.2.0 (2025-09-30) | |
  | CompeyDev/setup-rokit | MIT | v0.2.1 (2026-05-06) | |

  — [rojo](https://github.com/rojo-rbx/rojo/releases); [selene](https://github.com/Kampfkarren/selene/releases); [StyLua](https://github.com/JohnnyMorganz/StyLua/releases); [wally](https://github.com/UpliftGames/wally/releases); [rokit](https://github.com/rojo-rbx/rokit/releases); [setup-rokit](https://github.com/CompeyDev/setup-rokit)
- Jest Roblox also publishes to the Luau Package Manager (LPM) from 3.21.0. Five generic members get a `jest-` prefix there. — [CHANGELOG](https://github.com/Roblox/jest-roblox/blob/master/CHANGELOG.md)

### Inferences
- Wally 0.4 is alpha, so keep 0.3.2 for games.
- All recommended dev-only tools are permissive (MIT) or file-level copyleft (MPL-2.0). Nothing ships in the game except dev packages, which should be excluded from the published place by keeping Jest in a separate `test.project.json`.

### Gaps
- None material.

## Making game logic testable

### Takeaway
Split each feature into a pure "decide" module (prices, eligibility, state transitions; Lune-testable) and a thin "effect" layer that touches services. Inject services, clock and RNG through constructors or parameters. In Jest, use in-memory fakes for DataStore, MarketplaceService and Players instead of mocking the engine globally.

### Cited Findings
- The existing skill already says: separate domain logic from service calls, pass clocks and randomness as inputs, use a fake or in-memory store for local logic tests, and use a private test experience for real save and rejoin. — `C:/Users/PC/.claude/skills/roblox-development/references/programming.md` lines 11–21
- Halo & Horns has a "testable boundary between checking and handling an intent" (CommandBus). — [CommandBus.lua](https://github.com/sploithunter/HaloAndHorns/blob/2bb20c925ef15faa3de9cfcfb6f879ca8ddcc976/src/Shared/API/CommandBus.lua)
- Jest Roblox provides mock functions (`jest.fn`, `jest.spyOn`), fake timers, global mocks, retries (`jest.retryTimes`), snapshots, and a `JestMockRbx` package. — [docs tree](https://github.com/Roblox/jest-roblox/tree/master/docs/docs); [default.project.json](https://github.com/Roblox/jest-roblox/blob/master/default.project.json); [CHANGELOG](https://github.com/Roblox/jest-roblox/blob/master/CHANGELOG.md)
- Lune 0.10.5+ `roblox.registerService` and `implementMethod` can stub services on a Lune-side DataModel. — [Lune CHANGELOG](https://github.com/lune-org/lune/blob/main/CHANGELOG.md)
- OCALE tasks have real DataStore access. — [Luau Execution docs](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)

### Inferences
- Pattern for the skill:
  ```luau
  -- PurchaseService.luau: deps injected, defaults only at the top-level boot script
  local PurchaseService = {}
  function PurchaseService.new(deps: { store: Store, market: Market, now: () -> number })
  ```
  - Production code wires `DataStoreService:GetDataStore("x")`.
  - Tests pass a fake: a table with `GetAsync`, `SetAsync` and `UpdateAsync(key, fn)` backed by a Lua table, which can be made to throw to simulate throttling.
- Fakes beat `jest.spyOn(game, ...)`. They run in Lune too, they don't depend on engine security contexts, and they make retry and contention tests deterministic.
- Fake `Players` with plain tables `{UserId=1, Name="a"}` where the code only reads fields. Use real Instances only in Jest.
- `ProcessReceipt` logic should be a pure function `(receipt, profile) -> (decision, newProfile)` so idempotency (granting a purchase twice) is a Lune test.

### Gaps
- I did not read GlobalMocks.md or JestMockRbx in detail, so the exact API for mocking `game:GetService` in Jest Roblox is unverified.

## What stays a human playtest; multi-client tools

### Takeaway
Automated tiers cannot cover:
- **game feel** (camera, input latency, animation, audio)
- **real multi-client replication** under latency
- **physics-driven behaviour** (OCALE runs no physics)
- **mobile and console UI and touch**
- **device performance**

Use Studio "Server & Clients" with N players, the Device and Network Simulators, Team Test, and Studio testing APIs or the MCP for semi-automated checks.

### Cited Findings
- OCALE: "Physics simulation does not run", "Server and local scripts do not run automatically", and each task is a fresh, player-less server. — [Luau Execution docs](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)
- The existing skill already maps claims to Studio modes:
  - Test or Test Here for input and HUD
  - Server & Clients for contention and per-player state ("Two clients are often enough to start")
  - Network Simulator for latency, jitter and loss
  - a private test experience for persistence
  - Studio testing APIs (real-input simulation from plugins, multi-client test control)

  — `C:/Users/PC/.claude/skills/roblox-development/references/studio.md` lines 10–23; [Studio testing APIs](https://devforum.roblox.com/t/new-studio-testing-apis-and-assistant-improvements/4657854); [Device and network simulator](https://devforum.roblox.com/t/full-release-new-device-simulator-toolbar-and-network-simulator/4861695/1)
- The Studio MCP can start and stop play, run Luau in a Client or Server DataModel, simulate input and capture the screen. — [Studio MCP docs](https://create.roblox.com/docs/studio/mcp)
- jest-roblox-cli's internal-runner flags show that Roblox's own CI uses a headless renderer and virtual input, but that binary (`robloxdev-cli`) is internal. — [.lute/test.luau](https://github.com/Roblox/jest-roblox/blob/master/.lute/test.luau)

### Inferences
- The skill should require a short written playtest checklist per feature (what was felt or seen, on which device or profile, how many clients) alongside the green check script. It should not claim that replication or feel is "tested" from Jest alone.
- Jest in `studio-cli` or OCALE runs in a single server context with no clients. Client modules can be unit-tested only where they don't need a LocalPlayer.

### Gaps
- No public tool was found that runs N real clients headlessly from CLI or CI. Multi-client testing stays a Studio-based activity (manual, or agent-driven through the MCP).

## CI examples (GitHub Actions)

### Takeaway
Use a two-job workflow.
1. A **fast gate** with no secrets on every push or PR: rokit, wally install, selene, stylua --check, rojo build, lune tests.
2. An **engine test** job on push and same-repo PRs only (the API key is a secret): Jest through OCALE, with a concurrency group and a 5–10 min timeout.

### Cited Findings
- Roblox's Jest OCALE workflow:
  - uses `pull_request_target` + `push`
  - sets `concurrency: group: ocale-${{ github.event.pull_request.number || github.ref }}` with `cancel-in-progress: true`
  - sets `timeout-minutes: 5`, `environment: Public CI` and `permissions: contents: read`
  - installs tools with `Roblox/setup-foreman@v3`, then runs `wally install` and `lute run test ocale`, with env `ROBLOX_API_KEY`, `ROBLOX_UNIVERSE_ID` and `ROBLOX_PLACE_ID` from secrets.

  — [ocale.yml](https://github.com/Roblox/jest-roblox/blob/master/.github/workflows/ocale.yml)
- Halo & Horns' fast gate:
  - `jdx/mise-action@v2`, then `mise exec -- wally install`, then `chmod -R u+x` on mise installs (selene shipped without the exec bit), then `mise run ci`. `mise run ci` covers selene, stylua, rojo build and lune tests.
  - Comment: the Studio tier "needs an open Roblox Studio + the MCP; hosted runners have no Studio".

  — [HaloAndHorns ci.yml](https://github.com/sploithunter/HaloAndHorns/blob/2bb20c925ef15faa3de9cfcfb6f879ca8ddcc976/.github/workflows/ci.yml)
- `CompeyDev/setup-rokit@v0.2.1` installs rokit and the tools listed in `rokit.toml`, `aftman.toml` or `foreman.toml`. Inputs are `version`, `path`, `cache` and `token`. — [setup-rokit](https://github.com/CompeyDev/setup-rokit)
- The place-ci-cd-demo README warns that forks cannot run secret-based OCALE jobs without their own place and key. — [place-ci-cd-demo](https://github.com/Roblox/place-ci-cd-demo)

### Inferences
- Workflow skeleton (assembled from the verified pieces above; not run end-to-end):
  ```yaml
  name: CI
  on: { push: { branches: [main] }, pull_request: {} }
  permissions: { contents: read }
  jobs:
    fast:
      runs-on: ubuntu-latest
      steps:
        - uses: actions/checkout@v4
        - uses: CompeyDev/setup-rokit@v0.2.1
        - run: wally install
        - run: selene src
        - run: stylua --check src
        - run: rojo build default.project.json -o build/game.rbxl
        - run: lune run test
    engine:
      needs: fast
      if: github.event_name == 'push' || github.event.pull_request.head.repo.full_name == github.repository
      runs-on: ubuntu-latest
      timeout-minutes: 10
      concurrency: { group: ocale-${{ github.ref }}, cancel-in-progress: true }
      steps:
        - uses: actions/checkout@v4
        - uses: CompeyDev/setup-rokit@v0.2.1   # rokit.toml includes rojo + jest-roblox-cli
        - run: wally install
        - run: jest-roblox --backend open-cloud --formatters github-actions
          env:
            ROBLOX_OPEN_CLOUD_API_KEY: ${{ secrets.ROBLOX_OPEN_CLOUD_API_KEY }}
            ROBLOX_UNIVERSE_ID: ${{ vars.TEST_UNIVERSE_ID }}
            ROBLOX_PLACE_ID: ${{ vars.TEST_PLACE_ID }}
  ```
- Use `pull_request` (not `pull_request_target`) unless you understand the risk of running PR code with secrets. Roblox gates its use of `pull_request_target` behind an `environment`.
- Scope the API key to the test universe only, with `universe-places:write` and `universe.place.luau-execution-session:write`, plus an IP allowlist if possible.

### Gaps
- The YAML above was not executed. `stylua --check` reads `stylua.toml`, and selene needs `selene.toml` with `std = "roblox"`, both assumed present.

## Notes on the existing skill (`C:/Users/PC/.claude/skills/roblox-development`)

### Takeaway
The existing skill is accurate but has **no coverage of automated test runners**. It never mentions Lune, Jest, OCALE, `rocale-cli`, jest-roblox-cli, TestEZ or check scripts. I found nothing outright wrong in it. Its Studio MCP link points to the built-in server, which is correct now that the Rust server is archived. Its field notes already record that offline tests cover deterministic logic, with rendering and replication done in Studio.

### Cited Findings
- `SKILL.md` and its references cover Studio modes, the MCP, Rojo sync and testable-code guidance. Grep shows no mention of jest, lune, testez, run-in-roblox or Open Cloud execution. — local files `SKILL.md`, `references/programming.md`, `references/studio.md`, `references/field-notes.md`
- The built-in MCP is now the recommended path, and the standalone server ended on 2026-04-03. — [END release](https://github.com/Roblox/studio-rust-mcp-server/releases/tag/END)

### Inferences
- The new "roblox-testing" skill should add:
  - the three-tier model
  - the Lune code rules (string requires, no top-level `game`)
  - Jest Roblox install, layout and entry script
  - the studio-cli and Open Cloud commands with exit codes
  - the test-place isolation rule for OCALE (DataStores are real)
  - the CI skeleton
  - the "what stays human" checklist
- It should also tell agents never to use `jsdotlua/jest-lua`, TestEZ or `run-in-roblox` in new work, and say why.

### Gaps
- None.
