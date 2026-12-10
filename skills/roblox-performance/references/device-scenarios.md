# Device and workload scenarios

- **Baseline** — run a repeatable route with the lowest supported client tier and a representative device. Start from equivalent warm or cold conditions. Capture initial join and time to the first usable player action separately when startup is the issue.
- **Peak** — reproduce the heaviest expected view or action with representative concurrent player count, physics, effects, network traffic and assets loaded. Pair the client and server captures if the symptom spans both. Note which workload elements a bot or simulator cannot reproduce.
- **Soak and lifecycle** — after warmup, repeat join, respawn, travel or leave cycles. Compare memory and retained references at the same phase and player count. Choose a longer interval when the reported issue takes longer to emerge.

Keep graphics settings, hardware and route fixed for a before/after comparison. Choose FPS and memory targets from the actual devices and experience rather than using a generic part-count cap. [Roblox performance identification](https://create.roblox.com/docs/performance-optimization/identify)
