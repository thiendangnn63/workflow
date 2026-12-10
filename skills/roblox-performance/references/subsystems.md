# Subsystem checks

| Evidence | Inspect or measure |
|---|---|
| Script frame time | Callback frequency, polling, work per actor, allocations and cleanup. Benchmark native code only on suitable measured functions and supported targets. |
| Streaming or slow join | Initial replication size, heavy assets copied at startup, client lifecycle on stream-in/out and the specific Workspace property being varied. For Atomic models, verify initial descendants and stream-out behavior separately. |
| Physics | Moving assembly count, awake bodies, constraint costs, collision fidelity and network ownership. Check gameplay after simplifying collision. |
| Rendering and mobile asset memory | Visible geometry, repeated mesh/material reuse, shadow casting, particles, transparent layers, texture and mesh categories. Compare fixed camera views on the target device. |
| Retained memory | Growing Instances, player-keyed tables, callbacks, tasks and per-character state. Compare heap snapshots after matched cycles and trace ownership to the retained references. |

Change one relevant variable where feasible and verify the same route or workload. [Improve performance](https://create.roblox.com/docs/performance-optimization/improve), [instance streaming](https://create.roblox.com/docs/workspace/streaming), [native code generation](https://create.roblox.com/docs/luau/native-code-gen)
