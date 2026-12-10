---
name: roblox-optimization
description: Design for performance and implement targeted improvements in Roblox experiences, assets, and Luau systems. Use when planning a repeated asset or dense scene, reducing a measured rendering or simulation cost, or validating an optimization against the game's device and gameplay targets.
---

# Roblox optimization

Use [roblox-performance](../roblox-performance/SKILL.md) to identify the bottleneck and collect comparable measurements. Use `roblox-development` to resolve the game, worktree, and authoritative edit source. Use Roblox Studio MCP for Studio interaction. Continue with authorized file-based work when Studio access is unavailable and state which runtime checks remain.

## Pick the experiment

1. **Choose a representative workload.** For new content, build a small slice at the intended density, including repeated props, the longest sightline, and expected player or NPC activity. For a regression, reproduce the affected route, action, or lifecycle. Use the game's performance targets and a physical device representative of the intended low-end audience. Establish a baseline before setting a new budget. [Design for performance](https://create.roblox.com/docs/performance-optimization/design) · [Test on hardware](https://create.roblox.com/docs/performance-optimization/test-on-hardware)
2. **Tie the change to evidence.** Record the expensive scope, counter, or memory category and the intervention it suggests. State what should improve and what player-facing behavior must hold. Keep a baseline build and isolate each candidate so a regression can be attributed and reverted. For file-only work, label the change as a candidate and record the capture still needed.
3. **Validate the tradeoff.** Use the [measurement record](../roblox-performance/references/measurement-record.md) to compare matched builds, route, warmup, graphics, and workload. Compare the metric the change targeted and check neighboring costs, such as lower CPU time with worse peak memory. Exercise the affected gameplay at normal entry points. Keep changes whose gains repeat and preserve the project targets and acceptance criteria.

## Match the change to the cost

- **Rendering or asset memory.** If duplicate mesh or texture content is costly, import a reusable component once and place copies that share its content and material. If transparency or shadows dominate, simplify overlapping translucent surfaces or shadow-casting lights that contribute little from gameplay cameras. For a repeated prop or a revised modular scene, use the [asset optimization pass](references/asset-pass.md). [Improve rendering and asset memory](https://create.roblox.com/docs/performance-optimization/improve)
- **Physics.** Anchor permanent scenery and simplify measured collision or assembly costs. Match collision shape to interaction needs, with simple volumes for walls and floors and more fidelity where geometry matters. Audit collision, touch, and query consumers before disabling any of them. Recheck walkways, slopes, raycasts, interaction triggers, and dynamic assemblies as applicable. [Collision behavior](https://create.roblox.com/docs/workspace/collisions)
- **Streaming or slow joins.** Move server-only assets out of client startup paths and defer content beyond the first playable interaction. For large spaces, experiment with streaming based on join and route measurements. Use small Atomic models when their initial descendants must arrive together. Reserve persistence for dependencies that truly need continuous residency. Check join, traversal, return, respawn, and interactions while content arrives or leaves. [Instance streaming](https://create.roblox.com/docs/workspace/streaming) · [Improve load times](https://create.roblox.com/docs/performance-optimization/improve#load-times)
- **Script time, replication, or retained memory.** Reduce the frequency or quantity of measured work. Replace polling with change-driven updates, cache with an explicit invalidation point, or split a burst if the resulting latency stays acceptable. Send authoritative state changes at the necessary cadence and render cosmetic effects locally when clients have enough information. For growth after repeated cycles, fix the lifetime owner of connections, tasks, or instances and rerun the cycle. [Script, replication, and memory costs](https://create.roblox.com/docs/performance-optimization/improve)

In the handoff, name the exact candidate, summarize the measured gain and tradeoff, and link the captures and regression checks. Asset counts and Studio samples can support a hypothesis. Use representative runtime measurements for claims about device performance or capacity.

Append one Decisions log row in `.workflow/STATE.md` for each decision or change worth remembering, with the date, who, skill name, what changed, why, and files touched. Skip formatting and routine reruns.
