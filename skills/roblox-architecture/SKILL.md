---
name: roblox-architecture
description: Organize Roblox Luau projects and features across Rojo mappings, server and client entry points, typed module boundaries, dependencies, and startup lifecycles. Use when starting a project, integrating features, or debugging startup or source ownership.
---

# Roblox architecture

Use `roblox-development` for Studio target selection and sync. Start with the game's `default.project.json`, feature contract, and existing entry points. In a BOBLO project, also read `.workflow/STATE.md` for decisions about ownership and toolchain.

## Map the code and assets

- The BOBLO Rojo skeleton maps `src/server` to `ServerScriptService`, `src/client` to `StarterPlayerScripts`, and `src/shared` to `ReplicatedStorage`. Confirm the actual paths in the project file. Shared code and client dependencies are visible to clients. Mount private schemas, grant definitions and server-only packages under a server-only service. Keep credentials out of source and builds: store them in the experience's secrets store and read them in server code with `HttpService:GetSecret()`. [Secrets stores](https://create.roblox.com/docs/cloud-services/secrets)
- Record who owns each Rojo root, Studio-authored geometry, and shared or per-place assets. Inspect the target mapping before sync or export. Check the built artifact when adding packages or test mappings so server-only dependencies, test scripts and dev packages land only where intended.
- Keep features behind small typed ModuleScript interfaces. Export types from the module that owns them and use direct requires. For logic exercised by Lune, keep engine glue in the adapter and inject clocks, randomness or persistence where they affect behavior. Resolve imports in the mapped DataModel and in the pinned tools that load them. Module state is cached per Luau environment, so a client, server or Actor may have a different instance of that state.

## Bootstrap features

- Reuse the existing entry points. A small greenfield project can use one server entry Script and one client entry LocalScript with an explicit feature list or deterministic discovery. Check for duplicate registrations and report required module failures with feature context. Keep module loading free of side effects that depend on startup order.
- Initialize dependencies and register interfaces before accepting traffic. Keep `init` non-yielding when the bootstrap expects a synchronous registration phase. For asynchronous setup, represent readiness and failure explicitly. Run independent starts concurrently where useful and await readiness before running dependents. Keep dependency cycles visible and verify behavior on cold start.
- Connect the join handler, then process existing players. Use an idempotent registration keyed by player so a join during initialization is handled once. Cancel in-flight setup when the player leaves and give player and character resources explicit cleanup owners.
- Keep remote declarations with the owning feature and create or discover the shared instances during registration. Open request handling only once the corresponding server state is ready. Keep the configured replication and prediction model when wiring new features.

## Verify the integration

Run the project's existing check command and report what it covers. If adding `luau-lsp` analysis, regenerate a matching Rojo sourcemap, supply Roblox type definitions and the project's configured aliases and solver settings, and prove resolution with the pinned versions. Check startup in the intended Studio place, including a player already present and a failed required dependency when relevant.

Append one Decisions log row in `.workflow/STATE.md` for each decision or change worth remembering, with the date, who, skill name, what changed, why, and files touched. Skip formatting and routine reruns.

See [Rojo sync details](https://rojo.space/docs/v7/sync-details/), [ModuleScript](https://create.roblox.com/docs/reference/engine/classes/ModuleScript), and the [Plant reference project](https://create.roblox.com/docs/resources/plant-reference-project) for an example of single-entry tradeoffs.
