# Profiler guide

"Checked" means the linked page was read on that date and said what is written here.
"Per research" means it comes from the December 2026 research note and was not re-read.
Re-read a page before relying on a fact that a newer engine release may have changed.

## MicroProfiler: frame timing, client and server

Source: [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler), checked 2026-12-10.

**Open it**
- Studio or desktop client: Ctrl+F6 (Cmd+F6); the Identify page lists Ctrl+Alt+F6, so try both. Pause in Studio with Ctrl+P (per research).
- Mobile: Settings > MicroProfiler on, then from a machine on the same network browse to
  the IP address and port the device shows (the docs' example uses 1338). The web view shows the last 30 frames; append `/90` for more (per research).
  Mobile is the best target, because desktop frame caps hide spikes (per research).
- Server: join a live game you can edit, Developer Console (Ctrl+F9) > MicroProfiler > Server.
  Set frames (max 60) and start delay (max 4 s), then begin recording. The file path is printed.

**Dumps**
- Windows: `%LOCALAPPDATA%\Roblox\logs`. The UWP app uses a different path (see the page).
  macOS: `~/Library/Logs/Roblox` (per research). The mobile dump location is not documented; save
  from the web view instead (it saves a standalone `microprofile-<date>-<time>.html`, per research).
- Write the dump path into the measurement record. An agent can read these files from the shell.

**Read a frame**
- Orange bar: Jobs wall time > Render wall time. Jobs include scripts, physics, animation and
  networking, so orange does not mean "scripts".
- Blue bar: Render wall time > Jobs wall time.
- Red bar: two conditions, render-bound and GPU Wait > 2.5 ms.
- Then open the frame and find the longest labels. The colour picks the thread to look at; the
  labels and the frame's total duration name the bottleneck.
- Threads (per research): RBX Main (render prep, input, Humanoids, animation, tweens, sound, script
  resumes), RBX Worker (networking, physics, pathfinding), Render/GPU (Prepare, Perform, Present,
  includes 2D UI).
- Labels worth knowing ([Improve performance](https://create.roblox.com/docs/performance-optimization/improve), checked 2026-12-10, plus research):
  `updateInvalidatedFastClusters` over 4 ms points at avatar instantiation or modification;
  `computeLightingPerform`, `ShadowMapSystem`, `LightGridCPU` are lighting and shadows;
  `ProcessPackets` is remote payload CPU.
- Add your own labels with `debug.profilebegin("Label")` / `debug.profileend()` around suspect code.
  Keep labels in hot paths only while investigating.

**Compare captures**
- The web view offers flame-graph export and a diff (drag in a second dump, "Combine & Compare").
  Do not compare dumps from different places (per research).
- Assistant can analyse a paused capture in Studio, and Roblox says this also works through the
  Studio MCP server (checked 2026-12-10). Roblox also describes analysing exported dumps with LibMP:
  [announcement](https://devforum.roblox.com/t/automated-performance-profiling-with-microprofiler-and-assistant/4704417)
  (cited by the Codex review; not tested here). Treat an Assistant report as a lead to verify
  against the capture, not as the measurement.

## Script Profiler: Luau CPU

Source: [Script Profiler](https://create.roblox.com/docs/studio/optimization/scriptprofiler), checked 2026-12-10.

- Developer Console > ScriptProfiler, choose Client or Server. Sampling 1 kHz (default) or 10 kHz
  (more precise, more overhead). Sessions of 1/5/10 min or manual.
- Records CPU time only. Waiting or yielding threads do not show. A slow feature that mostly waits
  on the network will look cheap here.
- Views: Callgraph (grouped by frame task such as Heartbeat) or Functions (flat).
- Export JSON for before/after diffs. Fields: `Version`, `SessionStartTime`/`SessionEndTime` (ms),
  `Categories`, `Nodes` (`TotalDuration` in µs), `Functions` (`TotalDuration` µs, `Name`, `Source`,
  `Line`, `Flags`; bit0 IsNative, bit1 IsPlugin). Confirm the fields against your own export before
  writing a parser; a small Lune script that prints the top N functions by `TotalDuration` is enough.
- Native functions show `<native>`. `debug.dumpcodesize()` in the Command Bar (server view) reports
  native code size against the cap ([Native code gen](https://create.roblox.com/docs/luau/native-code-gen), per research).

## Memory tools

Source: [Improve performance](https://create.roblox.com/docs/performance-optimization/improve) and
[Identify issues](https://create.roblox.com/docs/performance-optimization/identify), checked 2026-12-10.

- Developer Console > Memory:
  - LuaHeap: high or growing suggests a leak.
  - InstanceCount: steady growth suggests instances your code still references.
  - PlaceScriptMemory: per-script breakdown.
  - PlaceMemory > GraphicsTexture, GraphicsMeshParts, Sounds: asset memory.
- LuauHeap snapshot comparison finds retained references
  ([announcement](https://devforum.roblox.com/t/introducing-the-luau-vm-memory-exploration-tools/2808362)).
  Take one snapshot after warmup, run N join/leave/respawn cycles, take another, diff.
- Server memory capacity tracks the peak connected player count (Identify issues, checked 2026-12-10).
  Compare actual memory usage at equivalent workloads and record current and peak player counts.

## Overlays and other tools

Source: [Identify issues](https://create.roblox.com/docs/performance-optimization/identify) and
[Instance streaming](https://create.roblox.com/docs/workspace/streaming), per research (Dec 2026).

- Performance Stats: Ctrl+Alt+F7. Debug Stats: Shift+Ctrl+F1..F5. FPS: Shift+F5.
- Render Stats (draw calls): Shift+F2 in the client.
- Network Stats: Shift+F3 (Shift+Ctrl+F3 in a Studio playtest); Shift+1 cycles panels, the
  fourth shows streaming regions.
- Developer Console Server Jobs: Heartbeat row, Steps Per Sec. Server Stats: ping.
- Print Join Size Breakdown (Studio Settings > Network): top 20 instances by size.
- Scene Analysis (Studio only): resource use per instance across client and server scenes.
- Creator Dashboard Performance page: aggregate memory, frame rate, heartbeat, crash rate from
  live players. For one player's session (min FPS, max memory, place version), use Observability > Sessions.
- Load time: no built-in tool. Use a stopwatch for the full join; a ReplicatedFirst LocalScript
  timing `os.clock()` to `game.Loaded` misses connection and avatar load.

## Agent access through Studio MCP

Sources: [Studio MCP](https://create.roblox.com/docs/studio/mcp), [MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler), checked via the Codex review 2026-12-10.

- List the tools the connection actually exposes at the start of the session. Do not rely on a
  remembered tool count.
- Typical loop: start a playtest, reproduce with navigation or input tools, run Luau on the Server
  and Client DataModels to print counters, read console output.
- Counters you print yourself are samples. Before reading a `Stats` member, check it exists on the
  [Stats class page](https://create.roblox.com/docs/reference/engine/classes/Stats) or wrap the read
  in `pcall` and print the error. `workspace:GetRealPhysicsFPS()` is listed on the Workspace
  reference (per research).
- Any loop that samples for longer than a few seconds prints a progress line per sample:
  `sample i/N, elapsed s, ETA s`.
- MCP clients can read and modify any place you can open, not only the open one (per research).
  Target the assigned place explicitly.
