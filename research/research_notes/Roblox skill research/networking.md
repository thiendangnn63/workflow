# Roblox client/server networking and security (state as of December 2026)

Scope: notes for a "roblox-networking" agent skill (pure Luau, Rojo/Wally/Selene/StyLua/Lune/Jest-Lua). Researched 2026-12-10.

Existing skill reviewed: `C:/Users/PC/.claude/skills/roblox-development/SKILL.md` and its `references/programming.md`. Its networking guidance is correct but generic. Nothing in it is wrong or outdated. Gaps it leaves, which this file covers:
- No numeric limits (about 500 req/s per client per remote type, 1000-byte unreliable cap).
- No NaN/inf specifics and no InvokeClient hazards.
- No ProximityPrompt, ClickDetector or DragDetector server-check gaps.
- No networking-library guidance and no single-registry pattern.
- No StreamingEnabled client rules.
- No Next Generation Replication attribute limits.
- No note that Server Authority went to Full Release on 2026-07-09. The skill links the docs but doesn't give the status.

---

## 1. Remote types: when to use each, limits, InvokeClient dangers

### Takeaway
- **RemoteEvent:** the default. Reliable and ordered.
- **UnreliableRemoteEvent:** for loss-tolerant, high-frequency, ephemeral data. Payloads over 1000 bytes are dropped.
- **RemoteFunction:** only client-to-server request/reply. Never `InvokeClient`.
- **BindableEvent:** same-side only.
- RemoteEvent and UnreliableRemoteEvent each have a shared client-to-server budget of about 500 requests/sec per client, per remote type.

### Cited Findings
- RemoteEvent is one-way and doesn't yield. It is reliable and ordered: lost messages are retransmitted while the recipient stays connected. — [Creator Hub: Remote events and callbacks](https://create.roblox.com/docs/scripting/events/remote)
- UnreliableRemoteEvent is for "data that changes continuously or isn't critical to game state". It guarantees neither delivery nor order, and has no ordering relationship with RemoteEvents or RemoteFunctions. — [Remote events and callbacks](https://create.roblox.com/docs/scripting/events/remote)
- UnreliableRemoteEvent reference: "Events with payloads larger than 1000 bytes are dropped." Lost events "are not resent". Delivery can also fail "to maintain optimal engine performance". It is "best used for ephemeral events, including effects that are only relevant for a short time." — [UnreliableRemoteEvent reference](https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent.md)
- Conflict on the size cap: a July 2024 DevForum report says the docs then stated **900 bytes**, and the poster's tests did not match a strict cap. Buffers appear to be compressed before the size check. No staff reply. Current docs say 1000. Treat the cap as about 900–1000 bytes after compression, and design for well under 900. — [DevForum: Incorrect size limit for UnreliableRemoteEvent](https://devforum.roblox.com/t/incorrect-size-of-data-being-sent-limit-specified-when-using-unreliableremoteevent/3048788)
- Throttling, quoted from the reference:
  - "RemoteEvents and UnreliableRemoteEvents both have a limit of approximately 500 requests per second, per client."
  - "This limit is shared among all remote events of the same type."
  - It applies to client-to-server `FireServer()`.

  — [RemoteEvent reference](https://create.roblox.com/docs/reference/engine/classes/RemoteEvent.md)
- When throttled, a RemoteEvent **delays** the excess messages and an UnreliableRemoteEvent **drops** them. — [Remote events and callbacks](https://create.roblox.com/docs/scripting/events/remote)
- Community reports suggest UnreliableRemoteEvent warnings appear above about 60/s sustained from a client. One user cites 500/s. No staff confirmation. — [DevForum thread (Sept–Dec 2025)](https://devforum.roblox.com/t/unreliableremoteevent-documentation-doesn%E2%80%99t-mention-any-limit-to-packets-per-second/3959995)
- Queuing behavior:
  - With no handler connected, a RemoteEvent queues messages, limited by count and memory. Past that it discards them and logs "Remote event invocation error".
  - An UnreliableRemoteEvent with no handler discards immediately.
  - A RemoteFunction with no callback queues the invocation.
  - Messages still undelivered at disconnect are lost.

  — [Remote events and callbacks](https://create.roblox.com/docs/scripting/events/remote)
- RemoteFunction: the caller yields until the response, and a thread can have only one invocation in flight. — [Remote events and callbacks](https://create.roblox.com/docs/scripting/events/remote)
- InvokeClient hazards:
  - If the client errors, the server errors.
  - If the client disconnects mid-invoke, `InvokeClient` throws.
  - **If the client never returns, the server yields forever.**
  - The docs recommend a RemoteEvent for actions that need no response.

  — [Remote events and callbacks](https://create.roblox.com/docs/scripting/events/remote)
- Argument rules:
  - Numbers, strings, booleans, Enums and Instances pass.
  - Non-string table keys (Instances, userdata, functions) become strings.
  - Functions arrive as nil.
  - Don't mix numeric and string keys, and don't leave nil holes.
  - Tables are copied, so identity is lost. Metatables are lost.
  - Instances the receiver can't see arrive as nil, e.g. ServerStorage descendants sent to a client, or LocalScript-created parts sent to the server.

  — [Remote events and callbacks](https://create.roblox.com/docs/scripting/events/remote)
- `OnServerEvent(player, ...)`: the engine supplies the Player as the first argument. `FireAllClients` and `FireClient` only work from a server Script. — [RemoteEvent reference](https://create.roblox.com/docs/reference/engine/classes/RemoteEvent.md)
- BindableEvent: the remote-events page only mentions it as having "more limited utility". — [Remote events and callbacks](https://create.roblox.com/docs/scripting/events/remote)
- Buffers: the Luau buffer type beta announcement says buffers sent over remotes should stay under 50 MB. It also says grouping small buffers into larger ones helps the automatic compression. — [DevForum: Introducing Luau buffer type](https://devforum.roblox.com/t/introducing-luau-buffer-type-beta/2724894)
- One community claim: each remote call carries roughly 9 bytes of overhead. Unverified. — [DevForum: Introducing UnreliableRemoteEvents (reply)](https://devforum.roblox.com/t/introducing-unreliableremoteevents/2724155/193)

### Inferences
- Rules for the skill:
  - Default to RemoteEvent.
  - Use UnreliableRemoteEvent only for state superseded by the next message: aim direction, cosmetic VFX, position streams. Never use it for purchases, damage confirmations or inventory.
  - Use RemoteFunction only client-to-server (`InvokeServer`), and the server handler must never yield on untrusted work.
  - Ban `InvokeClient`. Use a RemoteEvent pair, server to client and back, with a server-side timeout.
- BindableEvent/BindableFunction are for same-side, script-to-script signals. They don't cross the network, and they copy tables the same way. Prefer a plain Luau signal module or direct module calls inside one codebase. (Standard Roblox semantics. Not restated on the pages fetched.)
- Since the 500/s budget is shared per remote type, one chatty feature can throttle all other RemoteEvents of that client. Batch per-frame updates, and keep client fire rates at or under about 20–30 Hz for continuous data. Server Authority docs use 20–30 Hz for VR pose streaming.
- Never rely on ordering between a RemoteEvent and a property or attribute change.

### Gaps
- No official server-to-client rate or bandwidth limit was found. The old "50 KB/s" figure is community lore and is described as a soft limit.
- No official per-message size limit for reliable RemoteEvents, beyond the 50 MB buffer note.
- The exact compression algorithm isn't documented. The zstd claims are unverified.

---

## 2. Server authority and how exploiters abuse remotes

### Takeaway
The server decides everything consequential: currency, damage, hits, inventory, purchases, cooldowns, eligibility, positions used for rewards. Clients send *intent*. Exploiters can fire any remote with any arguments at any rate. That includes NaN/inf, wrong types, huge strings and tables, and references to instances they shouldn't touch. They can also fire ProximityPrompt and ClickDetector events regardless of client-side properties.

### Cited Findings
- Validate context and permission: distance to the shop, key ownership, character alive. Reject oversized payloads and tables passed where an Instance is expected. For Instance args, check `typeof(x) == "Instance"`, the class, and the location, e.g. `IsDescendantOf(ItemData)`. — [Creator Hub: Client-server boundary security](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- NaN passes `typeof(x) == "number"` but fails every comparison, so range checks silently pass. The docs' trading example creates fraudulent NaN gold offers. Reject with `math.isfinite()`, or test `x ~= x`. `math.huge` and `-1/0` can create infinite currency. — [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- Never trust the client's balance. In the shop example, the server checks affordability. — [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- Weapons: don't let the client name its victim. The client sends origin and hit point, and the server checks:
  - The origin is near the character, with latency tolerance.
  - The hit point is near the claimed part.
  - Nothing static blocks the line of fire.
  - Fire rate, ammo, team, alive state and reload state are valid.

  — [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- Remote design:
  - Limit the scope of each remote.
  - Never `require` code or load assets from remote args.
  - Never let clients pass arbitrary paths or instances for the server to delete or modify.
  - Remotes that change arbitrary instance state chain into larger exploits.

  — [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- Relays: the server is a "gatekeeper, not a relay". The secure lightning example checks, in order: `Vector3` type, no NaN components, per-player cooldown, spell attribute present, within range. Only then does it call `FireAllClients(player, pos)`. — [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- ProximityPrompt:
  - Exploiters can fire it even when `Enabled` is false on the server.
  - `Enabled`, `MaxActivationDistance` and `RequiresLineOfSight` are client-changeable.
  - Only `Triggered` has a server distance check. Hold and `TriggerEnded` events don't.
  - Hold events are accepted even when the server-side `HoldDuration` is 0.

  — [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- ClickDetector: the server performs **no checks**, and events fire at any distance. DragDetector: only `Enabled` and `PermissionPolicy` are respected. — [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- DataStore abuse:
  - Cap string lengths and the number of keys clients can add.
  - Table indices can't be NaN or nil.
  - Validate strings with `utf8.len()`, which returns nil plus the position of the first invalid character.
  - For trades: validate everything first, then commit. Revert all changes on any failure. The docs show a duplication exploit from a race condition.

  — [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- Purchases: grant only in `MarketplaceService.ProcessReceipt`, and make receipts idempotent. Never trust `PromptProductPurchaseFinished`, which can be spoofed. — [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- Client-owned parts:
  - Roblox can't verify physics on them. Exploiters can teleport parts, move them through walls or make them fly.
  - `Touched` can be fired by a client for parts it owns even when there was no real contact.
  - Unanchored parts can be taken over to bypass distance checks. Use anchored parts or server ownership for critical actions.

  — [Network ownership docs](https://create.roblox.com/docs/physics/network-ownership); [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)

### Inferences
- Checklist for every `OnServerEvent` and `OnServerInvoke` handler, in this order:
  1. Derive the actor from the `player` argument only. Ignore any player or userId sent in the payload.
  2. Rate-limit the call.
  3. Validate type and shape. Reject extra or missing fields and NaN/inf. Cap string lengths and table sizes. Check `utf8.len`.
  4. Resolve IDs to server-side data. Prefer string or number IDs over Instance refs. If you accept an Instance, check its class and `IsDescendantOf` an allowed container.
  5. Check state: alive, owns the item, phase, distance from the server's view of the character, cooldown.
  6. Compute the outcome on the server, mutate state, then replicate.
- Treat RemoteFunction return values from the server as display-only on the client.
- Avoid generic remotes such as `SetValue(path, value)` or `DoAction(name, ...)` that dispatch to arbitrary functions. Each remote should do one narrow, enumerated thing.

### Gaps
- No official list of the specific "huge table" limits that crash or lag a server. The rule "cap sizes yourself" is the only documented guidance.

---

## 3. Validation helpers and libraries

### Takeaway
Use `t` (osyrisrblx/t, MIT) for runtime type checks, or a small hand-written validator module. `t` is stable but quiet, with its last commit in March 2025. Guard (red-blox, MIT) sits in an **archived** repo, so don't start new code on it. Note that `t.number` does not reject NaN by itself, so add an explicit finite check.

### Cited Findings
- `osyrisrblx/t`: "A Runtime Typechecker for Roblox". MIT, not archived. Last commit 2025-03-11. Wally `osyrisrblx/t` version 3.1.1, though the latest git tag is v3.0.0. — [GitHub repo (via API)](https://github.com/osyrisrblx/t); [wally.toml](https://github.com/osyrisrblx/t/blob/master/wally.toml)
- Guard: the Wally package is `red-blox/guard` 1.0.1, in `red-blox/Util` under `libs/Guard`. That repo, which also holds `Ratelimit`, `Signal`, `Promise` and others, is MIT but **archived**, with its last push on 2024-07-25. — [red-blox/Util](https://github.com/red-blox/Util)
- The official docs show inline checks: `typeof` and `IsDescendantOf` for instances, `math.isfinite` for NaN/inf, `utf8.len` for strings. — [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- Static types don't validate payloads. The existing skill's programming.md says: "Narrow remote data with runtime checks. Static types do not validate network payloads." — local skill reference (`C:/Users/PC/.claude/skills/roblox-development/references/programming.md`)
- An example MIT template has a dedicated `Validate.luau` with bounded payload checks. — [Slime Factory Tycoon Validate.luau](https://github.com/DLinacre/slime-factory-tycoon/blob/67dae480587a2960554e822cdb547716736f4a9b/src/shared/Validate.luau)
- IDL networking libraries (Zap, Blink) validate received data against the schema before it reaches game code. That covers type and shape, not game rules. — [Blink README](https://github.com/1Axen/blink); [Zap README](https://github.com/red-blox/zap)

### Inferences
- Recommended minimal helper, about 30 lines in `ReplicatedStorage/Shared/Validate.luau`:
  - `isFiniteNumber(x)`: `typeof(x) == "number" and x == x and math.abs(x) ~= math.huge`, or `math.isfinite`.
  - `isInt(x, min, max)`.
  - `isString(x, maxLen)`, using `utf8.len` and a byte cap.
  - `isVector3Finite(v)`: check all components.
  - `isEnumMember(x, set)`.
  - `isInstanceOf(x, class, ancestor)`.
  - `isArray(x, maxLen, elemCheck)`: verify sequential integer keys only and count with `#` after verifying.
  - `isStrictRecord(x, schema)`: reject unknown keys.
- Wrap `t` checks with these finite checks if `t` is used.
- Validation code is pure Luau, so cover it with Jest-Lua or Lune unit tests that feed NaN, inf, huge strings, mixed tables and wrong types.

### Gaps
- I did not verify whether `t.number` rejects NaN in the current release. Assume it does not, and add an explicit check.
- No actively maintained successor to Guard was identified.

---

## 4. Rate limiting per player per remote

### Takeaway
Enforce rate limits on the server, per player, per action. Use a token bucket: capacity allows bursts, the refill rate sets the average. Clear the state on `PlayerRemoving`. The engine's own throttle (about 500/s shared) is far too loose to protect game logic.

### Cited Findings
- Apply rate limits to anything a client can trigger: remotes, Touched, ProximityPrompts, ClickDetectors. Also protect DataStore and BadgeService calls, expensive operations like cloning large models, and exploitable actions like teleports and currency. Client-side limits aren't enough. — [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- The official token-bucket module:
  - Per-user bucket with a capacity and a steady refill.
  - Call `allow(userId)` before protected logic.
  - Clear the user's bucket on `PlayerRemoving` to avoid leaks.

  — [Client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)
- The engine rate limit is about 500 req/s per client, shared per remote type. Excess reliable events are delayed and excess unreliable events are dropped. — [RemoteEvent reference](https://create.roblox.com/docs/reference/engine/classes/RemoteEvent.md); [Remote events and callbacks](https://create.roblox.com/docs/scripting/events/remote)
- Packet (Suphi) adds built-in per-heartbeat data limits on client events. — [Packet DevForum thread](https://devforum.roblox.com/t/packet-networking-library/3573907)

### Inferences
- Pattern: `RateLimiter.new(capacity, refillPerSec)`, one instance per remote or action, keyed by `player` or `UserId`. Clean up on `PlayerRemoving`. Use `os.clock()` for refill on the server. Under Server Authority, simulation code must use `time()`, but rate limiting lives outside the simulation.
- Over-limit requests should be silently dropped. Optionally count strikes and log, or kick on sustained abuse. Never error in a way that kills the handler.
- Combine with per-action cooldowns stored server-side, such as `lastFire[player]` checked against the weapon's fire interval plus latency tolerance.
- Put the limiter in the central remote registry (section 6) so every remote gets one by default.

### Gaps
- No official recommended numbers per action type. Pick them from game design.

---

## 5. Networking libraries

### Takeaway
For a small team, **plain RemoteEvents plus a central registry module, validation and rate limiting** is enough. If bandwidth matters, as with many entities, frequent updates or large player counts, use an **IDL code generator: Blink (most active) or Zap 0.6.x**. Both are MIT, compile a schema to Luau, and give buffer serialization, typed APIs and receive-side validation in one declared place. ByteNet is an option but less active. Don't use BridgeNet2 or Red.

### Cited Findings (license, maintenance status from the GitHub API on 2026-12-10)

| Library | Kind | License | Last release / activity | Status |
|---|---|---|---|---|
| **Blink** (`1Axen/blink`) | IDL compiler written in Luau, buffer networking | MIT | v0.18.9 on 2026-09-19; last push 2026-11-19 | Active |
| **Zap** (`red-blox/zap`) | IDL compiler, buffer networking | MIT | v0.6.29 on 2026-06-23. The 0.6.x branch is maintained by `sasial-dev`. A "rewrite" branch has been stale since 2024-07. | Maintained (0.6.x) |
| **ByteNet** (`ffrostfall/ByteNet`) | Runtime schema, buffer serialization | MIT | Wally `ffrostfall/bytenet` 0.5.0 on main. Last commit 2025-08-01. Latest GitHub tag v0.4.3 (2024-03). | Slow |
| **Warp** (`imezx/Warp`) | Dynamic, optional schema | MIT | 1.1.0-pre8 on 2026-10-09 (prerelease) | Active, but small (34 stars) |
| **Packet** (Suphi / 5uphi) | Buffer, batching | Permissive ISC-style grant in the post; no license file | v1.7. Creator Store model, not on Wally or GitHub. Thread started 2025-03-26. | Active thread. Forum users report bugs and vulnerabilities. |
| **BridgeNet2** (`ffrostfall/BridgeNet2`) | RemoteEvent wrapper | MIT | v1.0.0 on 2023-10-20 | **Superseded.** The README says to use ByteNet instead. |
| **Red** (`red-blox/red`) | Wrapper | MIT | **Archived**; last push 2024-02 | Dead |
| **Squash** (`Data-Oriented-House/Squash`) | SerDes only, not transport | MIT | v5.0.0 on 2026-01-04 | Maintained |

Sources:
- [Blink](https://github.com/1Axen/blink)
- [Zap](https://github.com/red-blox/zap) and [Zap docs](https://zap.redblox.dev/)
- [ByteNet](https://github.com/ffrostfall/ByteNet)
- [Warp](https://github.com/imezx/Warp)
- [Packet thread](https://devforum.roblox.com/t/packet-networking-library/3573907)
- [BridgeNet2](https://github.com/ffrostfall/BridgeNet2)
- [Red](https://github.com/red-blox/red)
- [Squash](https://github.com/Data-Oriented-House/Squash)

Library claims:
- Blink: an "IDL compiler written in Luau for ROBLOX buffer networking". It claims lower bandwidth and CPU than generic solutions, validates client data before it reaches game code, and makes traffic harder to snoop with RemoteSpy. It ships a Studio plugin. — [Blink README](https://github.com/1Axen/blink)
- Zap: "packs data into buffers with no overhead". It claims faster packing than Roblox's generic encoding and validates all received data. Its docs cover 0.6.x. — [Zap README](https://github.com/red-blox/zap)
- ByteNet: serializes Luau data into buffers with strict typing and a minimal API, and claims better performance than BridgeNet2. — [ByteNet README](https://github.com/ffrostfall/ByteNet)
- Packet: batches events into one, serializes into one buffer, supports float16 and float24, adds `Response()` for request/reply, supports unreliable events, and drops client events over a per-heartbeat data limit. The client fires at most 60 events/sec (v1.3). The author's bandwidth table is self-reported, e.g. CFrame at 12–18 bytes vs Roblox's 20. Forum comments allege vulnerabilities in the response and data-limit handling, which the author hasn't addressed on the page. — [Packet thread](https://devforum.roblox.com/t/packet-networking-library/3573907)
- BridgeNet2's README: "I strongly recommend you use ByteNet over BridgeNet2." — [BridgeNet2 README](https://github.com/ffrostfall/BridgeNet2)

### Inferences
- For this team (pure Luau, Rojo, Wally):
  - Start with plain remotes behind one registry module.
  - Adopt Blink or Zap when profiling shows network receive or send pressure, or when entity or replication streams exceed a few dozen updates per second.
  - IDL tools fit the "declare remotes in one place" requirement well. The `.blink`/`.zap` file *is* the registry, and the generated code is committed or built via a Lune script.
- An IDL library's schema validation covers *types*, not *game rules*. You still need ownership, distance, cooldown and rate-limit checks.
- Avoid Packet for production. It has no repo or license file, ships only as a Creator Store model (not Wally), and has reported vulnerabilities.

### Gaps
- No independent, current (2026) benchmark comparing Blink, Zap, ByteNet and plain remotes was found. All performance claims are the authors' own.
- I did not check whether Blink and Zap generate code compatible with Server Authority's ordering caveats.

---

## 6. Declaring remotes in one place

### Takeaway
Create every remote from one server-side registry, from a single declared list, and have clients look remotes up by name through a shared module. Parallel features then add entries to one list, and collisions show up in review. With Blink or Zap, the IDL file is that list.

### Cited Findings
- ReplicatedStorage can hold remotes, public configuration and shared modules. Keep server-only logic in ServerScriptService and ServerStorage. — local skill `references/programming.md`, citing [Script locations](https://create.roblox.com/docs/scripting/locations)
- The Halo & Horns MIT repo uses a small gameplay dispatcher with a testable boundary between checking and handling an intent. — [CommandBus.lua](https://github.com/sploithunter/HaloAndHorns/blob/2bb20c925ef15faa3de9cfcfb6f879ca8ddcc976/src/Shared/API/CommandBus.lua)
- Blink and Zap compile one IDL file into typed client and server modules. — [Blink](https://github.com/1Axen/blink); [Zap docs](https://zap.redblox.dev/)

### Inferences
- Plain-remote pattern:
  - `ReplicatedStorage/Shared/Remotes.luau` exports a frozen table: `{ BuyItem = { kind = "Event" }, Aim = { kind = "Unreliable" }, GetShop = { kind = "Function" } }`.
  - A server bootstrap script creates a `Remotes` folder with one instance per entry *before* any feature script runs.
  - On the client, `Remotes.get(name)` does `folder:WaitForChild(name, 10)` and errors on unknown names, so typos fail fast.
  - Server feature modules register handlers through `Net.onServer(name, validator, rateLimit, handler)`. The validator and limiter are required, so a remote can't be wired up without them.
- Naming convention: `Feature_Action`, e.g. `Shop_Buy`. Optionally put one folder per feature.
- Never create remotes from client code. They wouldn't replicate to the server. Never create them lazily inside features, because of race conditions.
- Selene/StyLua lint rule idea: forbid `Instance.new("RemoteEvent")` outside the registry.

### Gaps
- No official Roblox guidance on a remotes-registry convention. This is community practice.

---

## 7. Replication basics that bite

### Takeaway
- **Network ownership:** clients own unanchored parts near them, so physics state there is client-authoritative and spoofable.
- **Attributes vs ValueObjects:** attributes are the modern choice, and Server Authority uses them for state. Under Next Generation Replication they have hard limits: the first 64 replicate, and names and string values are capped at 50 chars.
- **Streaming:** under StreamingEnabled, which Server Authority forces on, client code must treat any workspace instance as possibly nil or streamed out.

### Cited Findings
Network ownership:
- The server owns parts by default and always owns anchored parts.
- Unanchored parts are auto-assigned to a nearby client based on proximity and hardware.
- `SetNetworkOwner(nil)` gives the part to the server, but the docs say to use it sparingly because it causes client jitter. `SetNetworkOwnershipAuto()` restores automatic handling.
- Ownership propagates across a mechanism's assemblies.
- In the vehicle example, the first passenger can steal ownership. Assign it to the driver from `VehicleSeat.Occupant`.
- Studio has a "Network owners" visualization.

— [Network ownership](https://create.roblox.com/docs/physics/network-ownership)

Attributes:
- `SetAttribute(name, nil)` deletes an attribute.
- `AttributeChanged` and `GetAttributeChangedSignal(name)` detect changes.
- Same-type changes "generally do arrive in order". A property change and a RemoteEvent may arrive in either order.

— [Attributes](https://create.roblox.com/docs/scripting/attributes)

Attribute names: alphanumeric plus `. - / _`, at most 100 chars, and no `RBX` prefix. Unsupported value types throw. — [Instance reference](https://create.roblox.com/docs/reference/engine/classes/Instance.md)

Under Server Authority / Next Generation Replication:
- Only the **first 64 attributes** on an Instance replicate.
- Attribute names are at most **50 chars**, and string values at most **50 chars**.

— [Server Authority docs](https://create.roblox.com/docs/projects/server-authority); [Full Release post](https://devforum.roblox.com/t/full-release-ship-fair-and-competitive-games-with-server-authority/4727993)

- Roblox says it is "actively exploring how we can loosen the restrictions" on attribute counts and payload sizes. NGR (`Workspace.NextGenerationReplication`) "significantly changes Roblox Networking/Synchronization behavior". — [DevForum search summary of NGR threads](https://devforum.roblox.com/t/heads-up-upcoming-rollout-of-improved-physics-replication/4618365)
- Reported NGR issues (user bug reports, not confirmed by staff):
  - Rubberbanding when the server sets a player's CFrame.
  - An undocumented 1024 KB batch limit that crashes when exceeded.
  - A single server write to a client-owned object applied many times.

  — [Rubberband report](https://devforum.roblox.com/t/workspacenextgenerationreplication-causes-rubberbands-when-manipulating-a-players-cframe/4795364); [1024 KB report](https://devforum.roblox.com/t/server-authority-nextgen-replication-undocumented-1024-kilobyte-limit-crash-if-you-exceed-the-limit-in-a-large-batch/4608715); [Repeated write report](https://devforum.roblox.com/t/nextgenerationreplication-a-single-server-write-to-a-client-owned-object-is-delivered-and-applied-many-times/4779616)
- A feature request to store buffers in attributes exists, which implies buffers aren't a supported attribute type. — [DevForum request](https://devforum.roblox.com/t/let-us-store-buffers-in-attributes/4777637)

Streaming:
- Streamed-out instances are parented to nil.
- Client-only property changes can be lost when an instance streams out and back in.
- Client-created instances don't stream out unless they are parented under server-created ones.
- `StreamingMinRadius` defaults to 64 and `StreamingTargetRadius` to 1024. Keep target above min.
- `StreamOutBehavior` Opportunistic is recommended.
- `ModelStreamingMode` options:
  - **Nonatomic** (default).
  - **Atomic**: `WaitForChild` the model, and its descendants arrive together.
  - **Persistent**: wait for `Workspace.PersistentLoaded`.
  - **PersistentPerPlayer**: use `Model:AddPersistentPlayer()`.
- Multiple foci: `Player.ReplicationFocus`, `Player:AddReplicationFocus()` / `RemoveReplicationFocus()`. Each adds server load.
- `Workspace.PredictiveStreamingMode` is opt-in.
- `StreamingIntegrityMode` `PauseOutsideLoadedArea` works with `Player.GameplayPaused`.

— [Instance streaming](https://create.roblox.com/docs/workspace/streaming)

### Inferences
- Use attributes for small, per-instance, replicated scalar state: health, team, state enum. Keep the count well under 64 and string values under 50 chars, so the code survives turning on Server Authority/NGR. ValueObjects remain valid for legacy code but add instances. For larger structured state, send it over a remote or a replication library, not attributes.
- Client code under streaming:
  - Never assume `workspace.Map.Door` exists. Use `WaitForChild` with a timeout only at init boundaries.
  - Prefer CollectionService `GetInstanceAddedSignal` / `GetInstanceRemovedSignal` plus `GetTagged`, which fire as tagged instances stream in and out.
  - Mark models that must exist whole as Atomic or Persistent.
- When the server sends an Instance reference to a client, it may arrive as nil if the instance isn't streamed in. The docs say non-visible instances arrive nil. Send IDs, or tag names plus IDs, instead.
- Server checks that use positions should read the *server's* view of the character. For client-owned physics such as the player's character and nearby unanchored parts, apply plausibility checks: speed and teleport-distance limits.

### Gaps
- No doc page confirmed the per-instance attribute count limit outside Server Authority/NGR. Legacy replication appears unlimited, but that is unverified.
- The docs never state outright that the character is always owned by its player. It is common knowledge, but not cited here.

---

## 8. 2025–2026 engine changes and deprecations

### Takeaway
Server Authority reached Full Release on 2026-07-09. It is opt-in via `Workspace.AuthorityMode = Server`, which forces NGR, the Input Action System, Deferred signals, StreamingEnabled and fixed simulation. It adds `RunService:BindToSimulation`, prediction and rollback. RemoteEvents are *not* synchronized with its timeline. No new remote class was added in 2025–2026. UnreliableRemoteEvent (late 2023) and the buffer type (late 2023) remain the newest networking primitives.

### Cited Findings
- Timeline: Early Access (2025) → Studio Beta → Client Beta → **Full Release** on 2026-07-09. — [Early Access](https://devforum.roblox.com/t/early-access-server-authority/3983188); [Studio Beta](https://devforum.roblox.com/t/studio-beta-build-fair-responsive-games-with-server-authority/4139157); [Full Release](https://devforum.roblox.com/t/full-release-ship-fair-and-competitive-games-with-server-authority/4727993); [Roblox newsroom, July 2026](https://about.roblox.com/newsroom/2026/07/creating-responsive-cheat-resistant-games-roblox-server-authority)
- Setting `Workspace.AuthorityMode` to `Server` auto-sets `NextGenerationReplication`, `PlayerScriptsUseInputActionSystem`, `SignalBehavior = Deferred`, `StreamingEnabled` and `UseFixedSimulation`. The options are Automatic and Server. — [Full Release](https://devforum.roblox.com/t/full-release-ship-fair-and-competitive-games-with-server-authority/4727993)
- APIs:
  - `RunService:BindToSimulation()` in a ReplicatedStorage ModuleScript, run on both sides.
  - Only members labeled "Simulation Access" may be used inside it.
  - `RunService:SetPredictionMode()` and `RunService:GetPredictionStatus()`.
  - Use `time()`, not `tick()`, `os.time()` or `os.clock()`.
  - Store state in attributes, written only from bound functions.
  - `Destroy()` and reparenting aren't allowed in the simulation. Record intent in an attribute and remove in `PostSimulation`.
  - Use InputActions, not `UserInputService.InputBegan`.
  - `Player:GetCameraState()` replaces the camera InputAction replication. `Player.InputContexts.CameraContext.CameraAction` was removed.

  — [Server Authority docs](https://create.roblox.com/docs/projects/server-authority); [Full Release](https://devforum.roblox.com/t/full-release-ship-fair-and-competitive-games-with-server-authority/4727993)
- RemoteEvents under Server Authority: "aren't synchronized with the shared timeline". Laser Tag shooting may mispredict. Roblox is considering synchronized remotes or a time-locked event API. Use remotes for discrete actions such as scoring, pickups and buttons. — [Full Release](https://devforum.roblox.com/t/full-release-ship-fair-and-competitive-games-with-server-authority/4727993); [Server Authority docs](https://create.roblox.com/docs/projects/server-authority)
- Known limits:
  - 8 active animation tracks per Animator.
  - 64 attributes per instance.
  - Server CPU use rises; Extended Services for Compute is suggested.
  - Mobile and console clients lag desktop updates by days.
  - Roblox says it is "not the right choice for every game". Client-authoritative physics remains the default.

  — [Full Release](https://devforum.roblox.com/t/full-release-ship-fair-and-competitive-games-with-server-authority/4727993)
- VR pose streaming example: UnreliableRemoteEvent at about 20–30 Hz. The server rate-limits it, rejects NaN and out-of-range values, and caps hand distance. — [Server Authority docs](https://create.roblox.com/docs/projects/server-authority)
- Studio Network Simulator (latency, jitter, loss) went to full release, useful for testing remotes under bad networks. — [DevForum: Device and network simulator](https://devforum.roblox.com/t/full-release-new-device-simulator-toolbar-and-network-simulator/4861695/1)
- In May 2026 a physics-replication improvement rollout was rolled back on 05/05/2026. At that point NGR was still described as beta because it changes remote-event behavior and property timing. — [Heads up: improved physics replication](https://devforum.roblox.com/t/heads-up-upcoming-rollout-of-improved-physics-replication/4618365)

### Inferences
- Skill rule: don't enable Server Authority casually. Decide per game, for competitive movement or physics. If enabled:
  - Gameplay state goes in attributes, within the NGR limits.
  - Gameplay input goes through InputActions.
  - Remotes are used only for discrete, non-timeline-critical actions.
- Even without Server Authority, write code assuming `SignalBehavior = Deferred`, since Server Authority forces it. Connected handlers then run later, not immediately inside `Fire`.
- Deprecated or avoid: BridgeNet2 (superseded), Red (archived), red-blox/Util and Guard (archived), `InvokeClient` (hazardous, not deprecated), `PromptProductPurchaseFinished` as purchase confirmation.

### Gaps
- I couldn't confirm whether NGR is now default-on for non-Server-Authority places as of December 2026. The May 2026 post called it beta, and later status is unknown.
- No official 2025–2026 change to the remote throttle numbers was found. The about 500/s figure is current docs text with no change date.
