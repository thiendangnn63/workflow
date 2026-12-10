---
name: roblox-performance
description: Diagnose and measure Roblox FPS, frame spikes, server heartbeat, slow joins, and memory growth. Use MicroProfiler, Script Profiler, or memory evidence to evaluate script, streaming, physics, rendering, and asset changes.
---

# Roblox performance

**REQUIRED BACKGROUND:** read the global `roblox-development` skill first. It already covers
finding the Studio target, measuring the same scenario before and after, profiler selection in
one line, streaming-safe lookups, cleanup owners, and Device/Network Simulator use. This skill
adds the measurement protocol, platform facts with sources, and subsystem checks.

**Core principle:** no capture, no claim. Every performance change is measure, change one thing,
measure again, under the same recorded scenario, and the result goes in a measurement record.

## When to use

- A symptom: FPS drop, spikes, hitching, heartbeat below 60, data ping far above ping, slow join,
  LuaHeap or InstanceCount climbing, crashes on low-end Android.
- A review of code or content that runs every frame, spawns many instances, moves assemblies,
  adds lights, particles, meshes, textures, or changes Workspace streaming properties.
- A feature or release gate that asks "does it hold up on the target devices?".

## The loop

1. **Write the scenario first.** Fill the header of [measurement-record.md](references/measurement-record.md):
   place version, device, graphics setting, duration, client or server vantage, player count,
   real or simulated clients. Pick the scenario from [device-scenarios.md](references/device-scenarios.md).
2. **Capture the baseline** with the tool that matches the symptom (table below). Save the file
   (dump HTML, Script Profiler JSON) and write its path in the record.
3. **Find the dominant subsystem before touching code.** Read the frame: is time in jobs (scripts,
   physics, animation, networking) or in render, and which labels are longest? A heartbeat drop
   can be physics, replication, or scripts. Do not guess from the symptom.
4. **Change one thing.** Smallest change that targets the dominant label.
5. **Capture again** under the identical scenario. Compare medians and spikes, not one frame.
6. **Record** before/after numbers, capture paths and verdict. Run the project's code gate when code changes.
7. **Confirm on target hardware** before making client FPS or client memory claims for that device. Measure server results in a representative server workload and label Studio or synthetic results by environment.

## Pick the profiler

| Symptom | First tool | Then |
|---|---|---|
| Client FPS low or spiky | MicroProfiler (Ctrl+F6; some pages say Ctrl+Alt+F6), on the phone via the IP and port the device shows | Script Profiler if jobs dominate |
| Server heartbeat low | Server MicroProfiler (Dev Console > MicroProfiler > Server) | Script Profiler, Server |
| One script suspected hot | Script Profiler (Dev Console), export JSON | `debug.profilebegin/end` labels |
| Memory growth / leak | Dev Console Memory: LuaHeap, InstanceCount, PlaceScriptMemory | LuauHeap snapshot diff |
| Asset memory, mobile crash | Memory tab PlaceMemory: GraphicsTexture, GraphicsMeshParts, Sounds | content audit |
| Slow join | Stopwatch + ReplicatedFirst `os.clock()` script; Print Join Size Breakdown | streaming settings |
| Draw calls | Render Stats (Shift+F2) | instancing and mesh audit |

Details, hotkeys, dump paths, capture limits and agent access: [profilers.md](references/profilers.md).

## Rules

- **Read frame colours correctly.** Orange: jobs wall time > render wall time (scripts, physics,
  animation, networking). Blue: render wall time > jobs wall time. Red: render-bound *and* GPU wait
  > 2.5 ms. The colour only points; the timing labels and the frame duration name the bottleneck.
- **Targets are project data.** 16.67 ms is what a 60 FPS frame takes, not a universal budget.
  Set targets per game from a baseline on its target devices and store them in
  `.workflow/perf/TARGETS.md`.
- Append one Decisions log row in `.workflow/STATE.md` for each decision or change worth remembering, with the date, who, skill name, what changed, why, and files touched. Skip formatting and routine reruns.
- **Platform limits are sourced and dated.** Server memory capacity is 6.25 GiB + 100 MiB x peak
  players, and Roblox advises staying below 50% of it (capacity is not headroom). Server heartbeat
  is capped at 60. A client crash rate above 2-3% in the Performance Dashboard is a signal to investigate, not a pass line. Sources and
  check dates: [platform-facts.md](references/platform-facts.md). If a fact there is older than the
  current engine release you are testing, re-read the linked page before relying on it.
- **Percentiles and trends, not snapshots.** Report median and worst frame (or p95 when you have
  enough frames), sustained heartbeat over the run, join time, and memory slope over 10-15 min.
- **Separate growth from warmup.** Memory rising during the first minutes or while streaming in is
  not a leak. A leak is growth that persists across repeated join/leave/respawn cycles.
- **Simulated load is labelled as such.** Server-side bots do not render and do not produce real
  client network traffic. Never report bot-run numbers as client FPS.
- **Agent-collected timings are samples.** `execute_luau` + `get_console_output` readings are
  spot samples, not profiler captures. Say which you have. Discover what the Studio MCP connection
  offers on each session; do not assume a fixed tool list.
- **Settings are experiments.** Streaming properties, Unified Lighting style, native code, Server
  Authority: explain the expected effect, then measure under this game's workload. No setting is
  "the cheap one" until measured.
- **Unverified engine behaviour stays conditional.** Planned late-2026 changes (draw distance,
  collision generation, physics solver) are announcements until you confirm them on the live
  Creator Hub page.

Subsystem checks (scripts, streaming, instances, physics, rendering, leaks):
[subsystems.md](references/subsystems.md).

## Common mistakes

| Mistake | Fix |
|---|---|
| Optimising without a baseline capture | Capture first; no capture, no change |
| "Orange means scripts" | Orange means jobs; read labels, physics or animation may dominate |
| Changing three things then measuring | One change per measurement |
| Inferring device FPS from a Studio run | Confirm on the lowest supported target device |
| Treating 512 px textures or 16.67 ms as platform rules | They are content and frame targets; confirm with measured memory and frame time |
| Blanket `--!native` | Use `@native` on measured hot functions; client native runs on Android only |
| Calling warmup memory a leak | Compare after repeated cycles, after warmup |
| Reporting a bot soak as client performance | Label vantage point and client type in the record |
| `workspace.Map.Door.Part` in a client script under streaming | Tag + CollectionService signals, or Atomic model then its initial descendants |
| Copying a lighting or streaming "best value" | Measure that value on this game's scenes |

## References

- [profilers.md](references/profilers.md): MicroProfiler, Script Profiler, memory tools, overlays, agent access.
- [measurement-record.md](references/measurement-record.md): the record template; copy it per run.
- [device-scenarios.md](references/device-scenarios.md): device and workload matrix, baseline/peak/soak/cycle scenarios.
- [subsystems.md](references/subsystems.md): checks for scripts, streaming, instances, physics, rendering, mobile memory, leaks.
- [platform-facts.md](references/platform-facts.md): every platform number used here, with source link and check date.
