# Roblox performance optimisation (state as of December 2026), for a "roblox-performance" agent skill

Scope: pure Luau, Rojo/Wally/Selene/StyLua/Lune/Jest-Lua. Priority: low-end Android phones. All facts carry a source; anything I could not source sits under Gaps or Inferences.

## 1. Measurement tools: what exists, how to capture, and what an agent can read

### Takeaway
Use the MicroProfiler (client: Ctrl+F6 / Ctrl+Alt+F6; server: Developer Console > MicroProfiler > Server) for frame timing, and the Script Profiler (Developer Console) for Luau CPU. Use the Developer Console Memory tab (LuaHeap, InstanceCount, PlaceScriptMemory, GraphicsTexture/MeshParts/Sounds) for leaks and asset memory. Measure on a real low-end phone, because Studio skews numbers. Built-in Studio MCP has 33 tools, none for profiling. An agent can only measure through `execute_luau` plus `get_console_output`, or by parsing saved dumps and exports from disk.

### Cited Findings
**Tool inventory and hotkeys**
- Developer Console (F9). Tabs include Memory (client memory breakdown), Server Jobs (Heartbeat row, "Steps Per Sec") and Server Stats (average ping) — [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)
- Performance Stats overlay (Ctrl+Alt+F7 / Cmd+Opt+F7): memory, CPU, GPU, network sent/received, ping. Debug Stats: Shift+Ctrl+F1..F5 for graphics, physics, network and FPS. Client FPS: Shift+F5 — [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)
- Scene Analysis (Studio only) compares resource use across client and server scenes and identifies the responsible instances — [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)
- The Creator Dashboard Performance Dashboard shows aggregate client/server memory, client frame rate, server heartbeat and crash rates — [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)
- Render Stats (Studio, or Shift+F2 in the client) shows draw-call and rendering stats — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Network Stats overlay: Shift+F3 live, Shift+Ctrl+F3 in a Studio playtest. Shift+1 cycles the panels, and the 4th is the Streaming view (region colours by Min/Target radius) — [Instance streaming](https://create.roblox.com/docs/workspace/streaming)
- "Print Join Size Breakdown" (Studio Settings > Network) lists the top 20 instances by size and the percentage by type. Use it for load-time audits — [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)
- Load time has no built-in tool. A ReplicatedFirst LocalScript using `os.clock()` and `game.Loaded` measures replication time, but not connection or avatar load — [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)

**MicroProfiler**
- Open with Ctrl+F6 (Cmd+F6) in Studio or the desktop client. Pause in Studio with Ctrl+P. On mobile: Settings > MicroProfiler On, then browse from a machine on the same LAN to `<device-ip>:1338`. That shows the last 30 frames by default; append `/90` for more — [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)
- Dumps: the desktop/Studio "Dump" menu auto-saves to `%LOCALAPPDATA%\Roblox\logs` (Windows), `...\Packages\ROBLOXCORPORATION.ROBLOX_<hash>\LocalState\logs\` (UWP) and `~/Library/Logs/Roblox` (macOS). The web UI saves a standalone `microprofile-<date>-<time>.html` — [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)
- Server capture: join a live game you can edit, then Developer Console (Ctrl+F9) > MicroProfiler > Server tab. Set frames (max **60**) and start delay (max **4 s**), then "Begin server recording". The file path is printed and saved to the same logs dir — [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)
- Reading frame colours: **orange** means Jobs wall time > Render wall time (scripts, physics, animation are the bottleneck). **Blue** means rendering-bound. **Red** means rendering-bound with GPU Wait > 2.5 ms (object complexity, texture size, VFX) — [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)
- Threads: RBX Main (render prep, input, Humanoids, animation/tweens, sound, script resumes), RBX Worker (networking, physics, pathfinding), Render/GPU (Prepare > Perform > Present, includes 2D UI) — [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)
- `debug.profilebegin("Label")` / `debug.profileend()` adds named scopes to the timeline — [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)
- Web-only features: the X-Ray memory-allocation view (C toggles count vs size), CPU or memory flame-graph export, and a diff flame graph (drag in a second dump, then "Combine & Compare"; don't mix places). Studio flame graphs are script-only — [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)
- Mobile is "the best profiling target", because desktop FPS caps hide spikes — [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)
- Scopes worth watching: `updateInvalidatedFastClusters` > 4 ms means excessive avatar invalidation. `computeLightingPerform`, `ShadowMapSystem` and `LightGridCPU` show lighting/shadow cost. `ProcessPackets` shows remote payload CPU — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- In Studio you can pause a capture and ask Assistant to analyse it. The docs say this is "also available through the Studio MCP server for automated agent loops" — [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)

**Script Profiler**
- Developer Console > ScriptProfiler, then pick Client or Server. Sampling is 1 kHz (default) or 10 kHz (more precise, more overhead). Sessions run 1/5/10 min or Manual. It records CPU time only, not sleeping or waiting threads. Views: Callgraph (grouped by frame task, e.g. Heartbeat) or Functions (flat) — [Script Profiler](https://create.roblox.com/docs/studio/optimization/scriptprofiler)
- The JSON export is machine-readable. It has `Version`, `SessionStartTime`/`EndTime` (ms), `Categories`, `Nodes` (TotalDuration in µs) and `Functions` (TotalDuration µs, Name, Source, Line, Flags). Flags bit0 = IsNative, bit1 = IsPlugin — [Script Profiler](https://create.roblox.com/docs/studio/optimization/scriptprofiler)
- Natively compiled functions show `<native>` in the Script Profiler and `[native]` in the Luau heap profiler. `debug.dumpcodesize()` (Command Bar, Server view) reports native code size against the limit — [Native code gen](https://create.roblox.com/docs/luau/native-code-gen)

**Studio MCP (agent access)**
- The built-in Studio MCP server is enabled via Assistant > ... > Manage MCP Servers > "Enable Studio as MCP server". Quick-connect supports Claude Code, Codex CLI and Cursor. stdio command on Windows: `cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`; on macOS: `/Applications/RobloxStudio.app/Contents/MacOS/StudioMCP` — [Studio MCP](https://create.roblox.com/docs/studio/mcp)
- 33 tools, none dedicated to profiling, memory or stats. The relevant ones are `start_stop_play`, `get_studio_state`, `execute_luau` (needs datamodel_type Edit/Client/Server), `get_console_output`, `screen_capture` (can record video during a playtest), `search_game_tree`, `inspect_instance`, `character_navigation`, `user_keyboard_input`/`user_mouse_input`, `http_get` (allowed Roblox docs, including the performance guides) and `subagent` (explore/playtest) — [Studio MCP](https://create.roblox.com/docs/studio/mcp)
- Security: MCP clients can read and modify any place you can open, not only the open one — [Studio MCP](https://create.roblox.com/docs/studio/mcp)

### Inferences
- Agent measurement loop: `start_stop_play`, then `character_navigation`/input to reproduce, then `execute_luau` on the Server and Client datamodels to sample counters and `print` them, then `get_console_output`. Since no profiler tool exists, samples must come from engine APIs called in Luau (e.g. the `Stats` service, `workspace:GetRealPhysicsFPS()`, which the Workspace reference lists, and `#workspace:GetDescendants()`). Verify each `Stats` API name before encoding it in the skill.
- Offline artifacts an agent can parse from the shell: MicroProfiler HTML dumps in `%LOCALAPPDATA%\Roblox\logs` and Script Profiler JSON exports. A Lune script could summarise the JSON (top N functions by TotalDuration, native flag) for review.
- Studio numbers are only a smoke test. The skill should require a final on-device check (Android, low-end) for any FPS or memory claim, per the docs' warning that Studio skews results.

### Gaps
- No documented CLI or Open Cloud API for capturing MicroProfiler or Script Profiler data. I found no ScriptProfilerService automation documented on the Script Profiler page.
- The MicroProfiler tag reference (`/microprofiler/tag-table`) and modes page were not fetched, so tags such as `LuaGc`, `waitingHybridScriptsJob` and `Heartbeat` lack sourced definitions here.
- The mobile dump file location is not stated by Roblox.

## 2. Concrete budgets and targets

### Takeaway
Roblox publishes few hard numbers. The firm ones are 16.67 ms/frame (60 FPS) on client and server, a server heartbeat cap of 60, the server memory formula 6.25 GiB + 100 MiB × peak players (keep below 50%), crash rate below 2–3%, textures ≤ 512² (minor ≤ 256²), and the 4× memory cost per resolution doubling. The audience to budget for is about 60% of Android players on 2–4 GB RAM. There are no official draw-call, triangle, instance-count, per-device memory or bandwidth budgets; derive those empirically per project.

### Cited Findings
- Frame budget: a frame > 16.67 ms is a problem (60 FPS); 33.33 ms = 30 FPS. Consistent frame time matters as much as average — [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler), [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)
- The client default FPS cap is 60, and Windows users can raise it to 240. To take the frame-rate manager out of a measurement, set Graphics Mode to manual at max quality — [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)
- The server heartbeat is capped at 60 FPS, and lower values indicate a problem (Server Jobs > Heartbeat > Steps Per Sec). Rising ping can be a symptom of low heartbeat — [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)
- Server memory limit = 6.25 GiB + 100 MiB × the largest number of connected players (30 players ≈ 9.18 GiB). Keep usage below 50%. Memory does not decrease when players leave — [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)
- Client memory warning signs: crash rate above 2–3% (especially a jump after an update) or crashes on target devices. Asset memory sits under PlaceMemory: GraphicsMeshParts, GraphicsTexture, Sounds — [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)
- Texture memory scales with pixel count, not file size: 1024² = 4× 512². Keep most images ≤ 512×512 and minor ones < 256×256. Compression or dropping alpha reduces download size, not memory — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Audience: Android is ~65% of a typical game's players. Of Android players, ~60% have 2–4 GB RAM, ~35% have 4–8 GB and ~5% have > 8 GB. Over 50% of players are on devices scoring 10,000–20,000 on Passmark. Example test devices: Infinix Smart 9, Moto G05, Oppo A18, Fire HD 10 (2023), plus one high-end (S22 Ultra). Run thermal tests of 10–15 min of active play and watch for steady FPS decline — [Test on hardware](https://create.roblox.com/docs/performance-optimization/test-on-hardware)
- Shadows are disabled entirely below graphics quality 4 — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Current low-end draw distance at quality level 1 is 200 studs. Roblox plans to raise the minimum to 500 (Late 2026, planned) — [RDC26 announcements](https://devforum.roblox.com/t/rdc26-what-we-announced/4865880)
- Physics adaptive stepping runs at 60/120/240 Hz. Fixed mode forces 240 Hz (4× per frame) and is significantly more expensive — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- MicroProfiler red frames mean GPU wait > 2.5 ms — [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)
- Streaming radius defaults are Min 64, Target 1024 studs — [Instance streaming](https://create.roblox.com/docs/workspace/streaming)
- A load time over "a few seconds" should prompt instance streaming. No precise target is given — [Test on hardware](https://create.roblox.com/docs/performance-optimization/test-on-hardware)

### Inferences
- Skill budget recommendation (project-set, not Roblox-official): target ≤ 16.6 ms p95 client frame time on a 2–4 GB Android baseline device, server heartbeat ≥ ~58 sustained, server memory < 50% of the formula, crash rate < 2%, and texture ≤ 512² with UI icons ≤ 256² on sprite sheets. Treat any per-device MB cap as a project-measured number recorded in the repo, not a constant.
- Since 60% of Android players are on 2–4 GB RAM and the OS kills apps under memory pressure, client memory growth during a 10–15 min session is a stronger signal than any single snapshot.

### Gaps
- No official numbers found for: client memory budget per device tier, draw calls per frame, triangle count per scene, part/instance count limits, sound memory budget, particle counts, or network bandwidth per player (in KB/s). Do not invent them in the skill.
- No official p95/p99 frame-time guidance. The docs only say spikes matter.

## 3. StreamingEnabled and ModelStreamingMode

### Takeaway
Streaming is on by default for new places. Roblox calls it the highest-impact client-memory and load-time lever. Only Workspace streams. Client code must tolerate parts being absent or removed (parented to nil, not destroyed). Use the Atomic/Persistent/PersistentPerPlayer modes deliberately, and use the recommended settings: StreamOutBehavior=Opportunistic, ModelStreamingBehavior=Improved, StreamingIntegrityMode=PauseOutsideLoadedArea.

### Cited Findings
- `Workspace.StreamingEnabled` is on by default for new places. It is not scriptable (set it in Studio). Only Workspace descendants stream; ReplicatedStorage and ReplicatedFirst do not — [Instance streaming](https://create.roblox.com/docs/workspace/streaming)
- Deferred from the initial join: BaseParts, Atomic/Persistent/PersistentPerPlayer models, and Nonatomic models under `ModelStreamingBehavior=Improved`, plus their descendants — [Instance streaming](https://create.roblox.com/docs/workspace/streaming)
- Stream-out removes the farthest regions first and never removes anything inside StreamingMinRadius. Streamed-out instances are **parented to nil, not destroyed** (ChildRemoved/DescendantRemoving fire). Local-only property changes can be lost on stream-out. Client-created instances are exempt unless parented under a server instance — [Instance streaming](https://create.roblox.com/docs/workspace/streaming)
- Physical (unanchored) assemblies stream as whole units. Anchored assemblies stream only the parts inside the radius. Moving assemblies with huge instance counts causes network/CPU spikes — [Instance streaming](https://create.roblox.com/docs/workspace/streaming)
- Properties and recommendations: `StreamingMinRadius` default 64 (keep). `StreamingTargetRadius` default 1024 (must be > Min; equal values cause pauses). `StreamOutBehavior` default LowMemory, recommended **Opportunistic**. `ModelStreamingBehavior` default Legacy, recommended **Improved**. `StreamingIntegrityMode` recommended **PauseOutsideLoadedArea**. `PredictiveStreamingMode` is opt-in (Enabled): it pre-streams respawn points and keeps recently left areas, and is skipped on constrained clients — [Instance streaming](https://create.roblox.com/docs/workspace/streaming)
- To reduce memory further, lower Min/Target radius and limit Persistent models — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- ModelStreamingMode:
  - **Nonatomic** (default) follows ModelStreamingBehavior. Under Legacy, the container and non-part children arrive at join and parts arrive later. Under Improved, the model streams in with its first eligible part and out with its last.
  - **Atomic**: all initial descendants arrive together, so client code should `WaitForChild` the model, not its parts.
  - **Persistent**: sent before `Workspace.PersistentLoaded` and never streams out. Use sparingly and wait on PersistentLoaded.
  - **PersistentPerPlayer**: Persistent for players added via `Model:AddPersistentPlayer()`, Atomic for everyone else.
  — [Instance streaming](https://create.roblox.com/docs/workspace/streaming)
- Replication focus defaults to the character's PrimaryPart. `Player.ReplicationFocus`, `AddReplicationFocus`, `RemoveReplicationFocus` change it. Each extra focus costs server work ("one player with nine moving foci is comparable to ten players"), and too many risk client OS termination. Client physics only simulates in streamed areas, even for Persistent instances — [Instance streaming](https://create.roblox.com/docs/workspace/streaming)
- Paused gameplay: read `Player.GameplayPaused` and listen for its change signal for custom UI. `GuiService:SetGameplayPausedNotificationEnabled(false)` hides the default UI — [Instance streaming](https://create.roblox.com/docs/workspace/streaming)
- SLIM LOD: set `Model.LevelOfDetail = SLIM` and `Workspace.EnableSLIMAvatars` for distant models and avatars. This needs streaming on and a place saved to Roblox (cloud transcoding). Humanoid models are excluded from static SLIM. Runtime geometry, material or part changes break SLIM rendering. It can take 1–2 min and a rejoin to appear — [SLIM docs](https://create.roblox.com/docs/workspace/streaming/slim), [SLIM client beta](https://devforum.roblox.com/t/client-beta-introducing-scalable-lightweight-interactive-models-slim/4034709)
- Test scripts that touch Workspace on join, because instances may not exist yet. Keep ReplicatedStorage lean (move big models and audio to ServerStorage). Keep ReplicatedFirst to loading-screen needs only. Never `PreloadAsync` all of Workspace, and don't wait for `RequestQueueSize == 0` — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)

### Inferences
- Client-code rules for the skill:
  1. Never index Workspace parts with `.` on the client. Use `WaitForChild` with a timeout only at real boundaries, or better, CollectionService `GetInstanceAddedSignal`/`GetInstanceRemovedSignal`, which naturally handle stream-in and stream-out.
  2. Treat `AncestryChanged` to nil as "streamed out", not "destroyed", and keep the cache keyed so it re-binds on stream-in.
  3. Put shared assets in ReplicatedStorage only if every client needs them at join; otherwise keep them in ServerStorage and clone on demand.
  4. Use Atomic for any model whose client script assumes all children are present (doors, vehicles, interactables).
- Anti-pattern for code review: a client `workspace.Map.Part` or `:WaitForChild()` with no timeout on a streamed part (it hangs forever if out of range).

### Gaps
- The defaults for StreamingIntegrityMode and PredictiveStreamingMode were not stated on the page.
- `RequestStreamAroundAsync` parameters and terrain-specific streaming were not fetched.
- The Workspace reference lists `MeshStreamingAndImprovedLods` (RolloutState) without a description.

## 4. Luau performance: native codegen, tables/buffers, allocation, RunService, task, Parallel Luau

### Takeaway
Do less per frame first. Then use `@native` selectively on hot numeric functions with typed (especially `Vector3`) parameters. Native code is a server win; on clients it currently runs only on Android. Avoid per-frame table/closure allocation, keep object shapes uniform, and use `table.create` and `vector`/`buffer`. Parallel Luau pays off only for many independent compute-heavy units following the serial-setup → parallel-compute → serial-commit pattern.

### Cited Findings
**Native code generation**
- Enable with `--!native` (whole script) or `@native` (per function). Behaviour is unchanged. It speeds up heavy numeric code with few engine API calls; tables math and especially `buffer` are good fits; hot per-frame functions gain the most and top-level code gains little — [Native code gen](https://create.roblox.com/docs/luau/native-code-gen)
- Where it runs: server scripts are supported. Client scripts are supported **only on Android** devices per the current docs — [Native code gen](https://create.roblox.com/docs/luau/native-code-gen). Community posts say iOS is blocked by Apple policy and that Studio runs native for LocalScripts, which can produce a Studio-vs-client mismatch — [DevForum: native flag client vs playtest mismatch](https://devforum.roblox.com/t/native-flag-client-vs-playtest-mismatch/4967076) (community, not official). The Spring 2026 roadmap lists native codegen for Android as an ongoing item, targeted mid-2026 — [Creator Roadmap 2026 Spring](https://devforum.roblox.com/t/creator-roadmap-2026-spring-update/4625473)
- Costs: higher server startup time and extra memory. Total native code per game is capped, and past the cap code runs interpreted. Roblox advises against blanket `--!native` — [Native code gen](https://create.roblox.com/docs/luau/native-code-gen)
- De-optimisers: `getfenv`/`setfenv`, builtins called with wrong types (e.g. `math.asin("x")`), arguments that mismatch type annotations, and breakpoints. Annotate parameters (especially `Vector3`) for specialised code. Hard limits: 64K instructions per block, 32K blocks per function, 1M instructions per script — [Native code gen](https://create.roblox.com/docs/luau/native-code-gen)

**Interpreter-level rules (luau.org)**
- Use `t.field` or constant-string keys. Construct objects with one full table literal. Keep shapes uniform, since varying keys defeats inline caching. Point `__index` directly at a table; avoid `__index` functions and deep chains — [Luau performance](https://luau.org/performance)
- `table.create(n[, v])` preallocates. Sequential fills into `{}` get predicted capacity. `#t` is usually O(1) (cached) — [Luau performance](https://luau.org/performance)
- Generalised `for k, v in t` is recommended; it performs like pairs/ipairs, and `for i=1,#t` is slightly slower — [Luau performance](https://luau.org/performance)
- Call builtins as `string.byte(s)`, not `s:byte()`, because method calls skip fastcall. Fastcall covers `assert`, `type`, `typeof`, raw*, most of `math` (not `noise`/`random`), `bit32` and some string/table functions — [Luau performance](https://luau.org/performance)
- `getfenv`/`setfenv`/`loadstring` deoptimise imports and disable inlining in that module — [Luau performance](https://luau.org/performance)
- Closures with no upvalues, or only immutable module-scope upvalues, are cached (identity can change, so don't key tables on them). Mutable upvalues allocate. Avoid creating temporary tables or userdata in tight loops. The native `vector` type (three 32-bit floats, 16 bytes per value) reduces GC pressure versus table vectors — [Luau performance](https://luau.org/performance)
- The GC is incremental and paced by heap size relative to live data. Large weak tables can use `__mode` with `s` (shrinkable) — [Luau performance](https://luau.org/performance)

**Scheduling**
- Limit work on high-frequency RunService events (PreRender, PreSimulation, PostSimulation, Heartbeat, PreAnimation) to things that truly need per-frame updates, such as the camera. Run everything else less often. Split large jobs across frames with `task.wait()`. Avoid recursive or large serialisation and deep-cloning big tables. Profile with `debug.profilebegin/end` — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Server tweens replicate every frame. Tween and run VFX on the client — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)

**Parallel Luau**
- Use Actors for real parallelism. Scripts within one Actor run serially, and nesting Actors is discouraged. Switch phases with `task.desynchronize()` and `task.synchronize()`. `RBXScriptSignal:ConnectParallel` runs a callback in parallel. `require()` cannot run in a desynchronised phase — [Parallel Luau](https://create.roblox.com/docs/scripting/multithreading)
- Thread safety levels are Unsafe (default when unspecified), Read Parallel, Local Safe and Safe. Instance writes are not allowed in parallel. `WriteVoxels` must run serially — [Parallel Luau](https://create.roblox.com/docs/scripting/multithreading)
- Communication: `Actor:SendMessage` (async) with `BindToMessage`/`BindToMessageParallel`, and `SharedTable` (atomic updates, structural-sharing clones) — [Parallel Luau](https://create.roblox.com/docs/scripting/multithreading)
- Worth it for many independent compute units: NPC logic, per-player hit/raycast validation, procedural terrain chunks. Not worth it for code that mostly mutates instances, because of synchronisation churn. Use more actors than cores (example: 64+ on a 4-core system), divided by logical unit. Long unyielding computations still block — [Parallel Luau](https://create.roblox.com/docs/scripting/multithreading)
- For server CPU still exhausted after optimisation, Roblox offers "Extended Services for Compute" — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve), [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)

### Inferences
- Since native codegen on clients only helps Android (the majority platform per the test-on-hardware page), `@native` on client hot paths is still worthwhile. Never rely on it for iOS or PC frame budgets. Always profile on-device, because Studio runs native where the live client may not.
- Selene can enforce some rules (deprecated `getfenv`/`setfenv`, globals). A per-frame-allocation lint is not built in. Review hot loops manually: no `{}`, closures, `string.format` or `Vector3.new` churn in tight Heartbeat loops when a reused value or `vector` works.
- Prefer event/attribute-change-driven updates over polling in Heartbeat. This matches the existing skill's "prefer change-driven updates" line.

### Gaps
- `buffer` performance guidance is not on luau.org/performance. Only the Roblox native-codegen page recommends buffers for math.
- RenderStepped/BindToRenderStep vs PreRender status (deprecation or recommended replacement) was not verified this session. The improve page lists PreRender alongside the newer events but does not discuss RenderStepped.
- No quantified overhead for actor messaging or synchronisation.
- The exact native code size cap is not stated (read it at runtime via `debug.dumpcodesize()`).

## 5. Physics

### Takeaway
Anchor everything that doesn't need simulation. Disable CanCollide, CanTouch and CanQuery on decorative parts. Choose Box or Hull collision fidelity (never default to PreciseConvexDecomposition). Keep adaptive stepping. Minimise constraints. Trim Humanoid states, or use AnimationController for static NPCs.

### Cited Findings
- Keep default adaptive stepping. Fixed forces 240 Hz — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Anchor parts that don't need simulation. Minimise constraints and joints; give ragdolls limits and NoCollisionConstraints — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- CollisionFidelity: Box for small or non-interactive anchored parts, Box or Hull for small/medium, and invisible custom collision parts for large complex meshes. Disabling collision frees collision geometry memory. Find offenders with the Explorer filter `CollisionFidelity=PreciseConvexDecomposition` — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Non-colliding parts should set `CanCollide`, `CanTouch` and `CanQuery` all false — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Humanoids: disable unused states via `Humanoid:SetStateEnabled()`. Use AnimationController for static NPCs and consider a custom controller for moving NPCs. Play NPC animations on the client at large counts. Pool NPCs; spawn and cull by player proximity. Avoid runtime resizing (rebuilds FastClusters). Animate procedurally via `Motor6D.Transform`, not C0/C1. Skinned MeshParts in a Model without a Humanoid rebuild clusters when moving — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Client physics only simulates in streamed regions — [Instance streaming](https://create.roblox.com/docs/workspace/streaming)
- Planned: a new auto-generated collision geometry algorithm with a debug overlay and performance/precision controls (Late 2026, planned) — [RDC26 announcements](https://devforum.roblox.com/t/rdc26-what-we-announced/4865880). An "improved physics solver" slipped from Early to Late 2026 on the roadmap — [Creator Roadmap 2026 Spring](https://devforum.roblox.com/t/creator-roadmap-2026-spring-update/4625473). Workspace exposes a `NextGenerationPhysicsSolver` RolloutState property — [Workspace reference](https://create.roblox.com/docs/reference/engine/classes/Workspace)

### Inferences
- Skill check: grep `.rbxm`/Rojo `.model.json` or audit in Studio via MCP `search_game_tree` for unanchored parts that never move, Precise fidelity meshes, and CanTouch=true on decorative parts. All of these are cheap fixes.
- Touched events: setting CanTouch=false on everything not used as a trigger removes it from touch processing. Spatial queries (`GetPartsInPart`, `GetPartBoundsInBox`) on demand are an alternative for triggers. This is inferred; Roblox's improve page does not quantify Touched cost.

### Gaps
- No sourced cost figures for Touched events or network ownership churn this session (the network-ownership docs page was not fetched).
- The status of `NextGenerationPhysicsSolver` (opt-in vs default) as of Dec 2026 is unverified.

## 6. Rendering

### Takeaway
On low-end mobile, rendering cost is driven by draw calls (instancing breaks unless mesh + SurfaceAppearance/texture + material match), overdraw from stacked transparency, shadows (off below quality 4 anyway), particles, and texture memory. Lighting.Technology is superseded by Unified Lighting (LightingStyle + PrioritizeLightingQuality), which has been live since 2025. Use RenderFidelity Automatic/Performance and SLIM LOD for distance.

### Cited Findings
- Draw calls: identical meshes instance into one call only when they share MeshContent and a matching SurfaceAppearance (or TextureContent); without those, materials must match. Upload each mesh once and duplicate it in Studio. Don't import whole maps (that creates duplicate asset IDs). Decals, textures and particles batch poorly. Changing ParticleEmitter properties has a large performance impact — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Triangles: `MeshPart.RenderFidelity` should be Automatic or Performance; reserve Precise for few meshes — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Avoid stacking partially transparent objects (overdraw) — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Shadows: `CastShadow=false` on small, distant or moving parts. `Light.Shadows=false` where unneeded. Limit light range, angle and count, and disable lights outside relevant areas. Shadows are fully off below quality level 4 — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Culling: frustum and occlusion culling are automatic. Indoors, consider room/portal systems — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- LOD: streaming plus `Model.LevelOfDetail = SLIM`, plus `Workspace.EnableSLIMAvatars` — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Textures: tint with `SurfaceAppearance.Color` instead of per-colour textures. Use sprite sheets with `ImageRectOffset`/`ImageRectSize`, and trim sheets for maps — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- **Unified Lighting (fully live, post updated 23 Jul 2025)** replaces `Lighting.Technology` with `LightingStyle` (Realistic/Soft) + `PrioritizeLightingQuality`. Existing places were auto-mapped: Future → Realistic + prioritise quality, ShadowMap → Soft + prioritise quality, Voxel → Soft + don't prioritise — [Unified Lighting is fully live](https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512). The Technology enum is marked superseded by LightingStyle, and Compatibility is deprecated — [Technology enum](https://create.roblox.com/docs/reference/engine/enums/Technology.md)
- `PrioritizeLightingQuality=true` keeps advanced shadows and shaders up close as quality scales down; false prioritises view distance. `ShadowSoftness` (0–1) applies only with Realistic. `GlobalShadows` toggles shadows — [Lighting](https://create.roblox.com/docs/environment/lighting)
- Web Play switched to WebGPU on 19 Nov 2026. Early testers cite performance and stability as the main issues — [WebGPU Web Play](https://devforum.roblox.com/t/sharper-web-play-rendering-with-webgpu/4996719)

### Inferences
- For low-end-first games: `LightingStyle=Soft` and `PrioritizeLightingQuality=false` is the cheapest Unified Lighting configuration (the Voxel mapping). Use Realistic only if profiled on the baseline device. Any skill text that says "set Lighting.Technology to Voxel/ShadowMap/Future" is outdated.
- Workflow for draw-call reduction: Render Stats (Shift+F2) before/after, plus MicroProfiler blue/red frames as the trigger to look at rendering rather than scripts.

### Gaps
- No sourced cost data this session for CanvasGroup, ViewportFrame, Beam/Trail, or SurfaceAppearance/PBR versus plain material. Do not quote numbers. Profile instead.
- No official per-frame draw-call or triangle budget.

## 7. Server performance and memory leaks

### Takeaway
Watch server heartbeat (Steps/sec, ≤ 60 cap), ping vs data ping, and memory against the 6.25 GiB + 100 MiB × peak players formula. Most leaks are connections that are never disconnected, per-player tables not cleared on PlayerRemoving, and characters/players never destroyed. Enable `Workspace.PlayerCharacterDestroyBehavior`, or destroy them manually with `task.defer`.

### Cited Findings
- Memory watch values: LuaHeap (high or growing means a leak), InstanceCount (steady growth means uncollected instances), PlaceScriptMemory (per-script) — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Disconnect every connection, via `:Disconnect()`, `Destroy()` on the owning instance, or destroying the script — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Enable `Workspace.PlayerCharacterDestroyBehavior`, or destroy players and characters on `PlayerRemoving`/`CharacterRemoving` using `task.defer`. Remove player entries from tables; growing tables raise both memory and iteration cost — [Improve performance](https://create.roblox.com/docs/performance-optimization/improve). The property is "Not Scriptable" (set it in Studio) — [Workspace reference](https://create.roblox.com/docs/reference/engine/classes/Workspace)
- Data ping ≥ network ping. A large gap means replication queueing (the server produces data faster than the network or client can consume). Inspect it with the MicroProfiler network view. Large or frequent remote payloads cost CPU in ProcessPackets. Replicate on change, not every frame. Throttle input-driven replication. Send deltas, not full inventories. Strip animation metadata from often-cloned rigs. Load large hierarchies in chunks across frames — [Identify issues](https://create.roblox.com/docs/performance-optimization/identify), [Improve performance](https://create.roblox.com/docs/performance-optimization/improve)
- Use LuauHeap snapshot comparison for retained references (already referenced in the existing skill) — [LuauHeap announcement](https://devforum.roblox.com/t/introducing-the-luau-vm-memory-exploration-tools/2808362)
- Free models with obfuscated scripts can generate thousands of instances and inflate load time — [Identify issues](https://create.roblox.com/docs/performance-optimization/identify)

### Inferences
- Leak checklist for review:
  1. Every `:Connect` inside a per-player, per-character or per-round scope has a stored connection or a Trove/Maid-style owner cleaned on PlayerRemoving, CharacterRemoving or round end.
  2. Every `players[player]` / `data[player.UserId]` has a matching delete.
  3. Weak-keyed caches are used where appropriate.
  4. `task.delay`/`task.spawn` loops check a lifetime flag.
  5. Streamed-out instances held in client tables are not leaks per se (they are parented to nil, not destroyed), but stale strong references to them are.
- An agent-run soak test: in a playtest, sample LuaHeap and InstanceCount via `execute_luau` every N seconds while bots or simulated input join, leave and respawn repeatedly, and flag monotonic growth.

### Gaps
- The default value of `PlayerCharacterDestroyBehavior` in Dec 2026 is not confirmed.
- No official per-player bandwidth ceiling found.

## 8. 2025–2026 engine changes and deprecations affecting performance

### Takeaway
Shipped or live: Unified Lighting (Technology superseded, 2025), streaming on by default with Improved model streaming and SLIM LOD, client native codegen on Android only, the built-in Studio MCP server with Assistant-based MicroProfiler analysis, and WebGPU Web Play (Nov 2026). Planned but not shipped as of these sources: 500-stud minimum draw distance on low-end, new collision-geometry generation, the improved physics solver, and an Observability Platform (all "Late 2026"). There was also a February 2026 client FPS regression that staff acknowledged.

### Cited Findings
- Unified Lighting is fully live and replaces Lighting.Technology — [DevForum](https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512), [Technology enum](https://create.roblox.com/docs/reference/engine/enums/Technology.md)
- SLIM (Scalable Lightweight Interactive Models) LOD for models and avatars; client beta, now documented — [SLIM beta post](https://devforum.roblox.com/t/client-beta-introducing-scalable-lightweight-interactive-models-slim/4034709), [SLIM docs](https://create.roblox.com/docs/workspace/streaming/slim)
- Native codegen on the client is supported only on Android; the roadmap targeted Android work for mid-2026 — [Native code gen](https://create.roblox.com/docs/luau/native-code-gen), [Roadmap 2026 Spring](https://devforum.roblox.com/t/creator-roadmap-2026-spring-update/4625473)
- Studio MCP server (33 tools) is built into Studio. MicroProfiler analysis via Assistant/MCP — [Studio MCP](https://create.roblox.com/docs/studio/mcp), [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)
- RDC26 planned items: low-end minimum draw distance 200 → 500 studs (Late 2026), improved collision geometry generation (Late 2026), an Observability Platform tracing client sessions and logs (Late 2026), material layering and response (Mid 2027) — [RDC26](https://devforum.roblox.com/t/rdc26-what-we-announced/4865880)
- The improved physics solver slipped Early → Late 2026 — [Roadmap 2026 Spring](https://devforum.roblox.com/t/creator-roadmap-2026-spring-update/4625473)
- WebGPU for Web Play (19 Nov 2026) — [DevForum](https://devforum.roblox.com/t/sharper-web-play-rendering-with-webgpu/4996719)
- February 2026: users reported large FPS drops after a client update. Staff acknowledged a performance regression, with the cause not yet found at the time of the post — [DevForum engine bug thread](https://devforum.roblox.com/t/horrendous-performance-after-the-latest-client-update/4312393)
- Workspace RolloutState/perf properties present: `MeshStreamingAndImprovedLods`, `NextGenerationPhysicsSolver`, `UseFixedSimulation`, `LayeredClothingCacheOptimizations`, `RenderingCacheOptimizations`, `ClientAnimatorThrottling`. `InterpolationThrottling` is deprecated — [Workspace reference](https://create.roblox.com/docs/reference/engine/classes/Workspace)

### Inferences
- The skill should date-stamp "planned" items and tell agents to re-check the Creator Hub before relying on them. RolloutState properties change default behaviour over time, so record their values in the place file or Rojo project.

### Gaps
- I could not confirm whether the RDC26 "Late 2026" items had shipped by 10 Dec 2026.
- The resolution of the February 2026 regression is not confirmed.

## 9. Review of existing skill (C:/Users/PC/.claude/skills/roblox-development)

### Takeaway
The existing skill is generic and correct but thin on performance. It has one line on measuring before/after in programming.md and one profiler line in studio.md. Nothing in it is wrong. Its gaps are what a "roblox-performance" skill should add.

### Cited Findings
- programming.md says to "measure with the same scenario... prefer change-driven updates", and links the performance-optimization hub. studio.md names Script Profiler, MicroProfiler and LuauHeap, and says to measure frame rate and memory on a physical device. These are consistent with [Identify issues](https://create.roblox.com/docs/performance-optimization/identify) and [Test on hardware](https://create.roblox.com/docs/performance-optimization/test-on-hardware).
- programming.md already warns that streamed instances may arrive late or stream out, and links [Instance streaming](https://create.roblox.com/docs/workspace/streaming).

### Inferences
- Missing from the existing skill, and the new skill should cover:
  1. Numeric targets (16.67 ms, heartbeat 60, server memory formula, < 50%, crash < 2–3%, texture ≤ 512²).
  2. Hotkeys and dump paths.
  3. Server MicroProfiler capture limits (60 frames / 4 s delay).
  4. Script Profiler JSON export format for offline parsing.
  5. Recommended streaming property values and ModelStreamingMode rules.
  6. Native codegen (server everywhere, client Android-only, Studio mismatch).
  7. Parallel Luau decision rule.
  8. Physics/rendering checklists.
  9. Unified Lighting (no Lighting.Technology).
  10. A leak checklist.
  11. The Studio MCP limitation (no profiler tool) and the `execute_luau` sampling workaround.
- Nothing outdated found in the existing skill. It never mentions Lighting.Technology or other deprecated APIs.

### Gaps
- I did not verify that every URL in the existing skill still resolves.
