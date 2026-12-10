---
name: roblox-networking
description: Design and review Roblox remotes, server-side request validation and rate limits, replicated state synchronization, and streaming-aware client behavior. Use when adding client-to-server actions or debugging replication and multiplayer consistency.
---

# Roblox networking

Use `roblox-development` for Studio targeting and multi-client verification. Trace each player action through the client input, server decision, authoritative mutation and updates to the affected clients.

## Define the contract

- Use a `RemoteEvent` for messages and an `UnreliableRemoteEvent` for disposable, unordered updates such as transient effects. Use a `RemoteFunction` only for a short request that needs a response and can tolerate yielding. Avoid server-to-client `InvokeClient` for gameplay decisions because it can block indefinitely. Use an event and a bounded, correlated response where a client reply is needed.
- Declare a narrow intent per action. Take the caller from Roblox's handler argument and compute permission, price, inventory, distance and resulting state on the server. Apply the same checks to actions entering through prompts, click detectors, or shared helpers. Keep request registration tied to feature readiness and reject duplicate remote definitions.
- Use the documented unreliable payload cap of 1,000 bytes and leave headroom for encoding. Client `FireServer()` calls are throttled at approximately 500 per second per client, shared across all remotes of the same type. Set much smaller, feature-specific sustained and burst limits based on expected input and server work. [UnreliableRemoteEvent](https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent.md), [RemoteEvent throttling](https://create.roblox.com/docs/reference/engine/classes/RemoteEvent.md#throttling)

## Handle and replicate actions

1. Apply cheap limits before expensive work. Bound payload depth, length, numeric ranges, decoding cost and fan-out. Require finite numbers, validate text encoding where applicable, and resolve IDs or Instances against a server-owned collection. Rate-limit per actor and action, and clear limiter and pending state on leave.
2. Check authoritative object and player state immediately before committing. If a request yields, recheck state or serialize the mutation. Use an operation ID with a server-defined scope where retransmission could repeat an effect. Send the outcome only to clients entitled to see it.
3. Subscribe to deltas before requesting the initial snapshot. Buffer deltas until the snapshot supplies a revision, discard older updates, and apply newer updates in order. Track revisions per visible stream if recipients receive different subsets. Resync when the client sees a gap that it cannot recover from. Keep transient effects independent of durable state and validate reconnect or late join.
4. Treat streamed client Instances as a changing view. Resolve targets by stable identity where practical and clean up when they stream out. Avoid relying on inline event delivery. Where Server Authority is configured, use the project's prediction and rollback APIs for state that participates in simulation. Ordinary requests and effects can still use remotes where the feature permits.

Exercise validation and limiting with local unit tests. Use two Studio clients to verify the real action, recipient scope, reconnect and convergence under the relevant network conditions. Report server state and client observations separately.

Append one Decisions log row in `.workflow/STATE.md` for each decision or change worth remembering, with the date, who, skill name, what changed, why, and files touched. Skip formatting and routine reruns.

See [Creator Hub boundary validation](https://create.roblox.com/docs/scripting/security/client-server-boundary), [instance streaming](https://create.roblox.com/docs/workspace/streaming), and [Server Authority](https://create.roblox.com/docs/projects/server-authority).
