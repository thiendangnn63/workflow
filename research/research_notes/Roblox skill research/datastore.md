# Roblox player data persistence (DataStores), state as of December 2026

Scope: notes for a "roblox-datastore" agent skill (pure Luau, Rojo/Wally/Selene/StyLua/Lune/Jest-Lua). Research date 2026-12-10. Library metadata was taken from the GitHub API and the Wally registry API (api.wally.run) on that date.

## Q0. What the existing roblox-development skill covers, and what is missing or outdated

### Takeaway
The existing skill (`C:/Users/PC/.claude/skills/roblox-development/`) has one correct but thin persistence bullet (`references/programming.md` line 20), one Studio-access row (`references/studio.md` line 19/21) and a link to the ProfileStore thread (`references/field-notes.md` line 10). Nothing in it is wrong. It does not cover session locking, limits, error codes, BindToClose, ProcessReceipt, migrations, testing, MemoryStore/OrderedDataStore or RTBF.

### Cited Findings
- programming.md says: calls can fail and yield, keep them server-side, budget retries, use UpdateAsync for concurrent writes, the callback cannot yield and may be rerun, keep side effects out of it, treat a failed read differently from a missing record, keep migrations compatible. All of these match current docs. — [Data stores best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices); [Data stores](https://create.roblox.com/docs/cloud-services/data-stores.md)
- studio.md recommends a separate private test experience for persistence. This matches the docs' warning that Studio uses the same data stores as the live game. — [Data stores](https://create.roblox.com/docs/cloud-services/data-stores.md)

### Inferences
- The new skill should add: concrete limits (2026 unified budgets, 500 MB storage base), the error-code table, a session-locking library choice (ProfileStore), BindToClose behavior, receipt idempotency, migrations, MemoryStore/Ordered limits, mocks, and RTBF templates.
- When the general skill is updated, its programming.md persistence bullet could link the new datastore skill. No line in it needs to be removed.

### Gaps
- The existing skill gives no numbers, so there is nothing numeric to mark outdated.

## Q1. DataStoreService limits, quotas, throttling and error codes (current)

### Takeaway
Since July 29, 2026, in-game and Open Cloud requests share a per-experience, per-minute budget per request type (base 300 + CCU × multiplier). Per-server defaults still apply and can be raised with `DataStoreService:SetRateLimitForRequestType()`. Storage is 500 MB + 1 MB per lifetime user. Values are at most 4,194,304 characters per key. Each key has a throughput limit of 4 MB/min written and 25 MB/min read.

### Cited Findings
**Request budgets (current docs page)**
- Experience-level, per minute, shared by game servers and Open Cloud (cu = concurrent users). The same values apply to standard and ordered stores:
  - Read (Get, GetVersion, GetVersionAtTime, the read half of UpdateAsync): 300 + cu×40
  - Write (Set, Increment, the write half of UpdateAsync): 300 + cu×20
  - List (ListDataStores, ListKeys, ListVersions, GetSorted): 300 + cu×2
  - Remove: 300 + cu×40
  - UpdateAsync consumes both the read and the write budget. — [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)
- Server-level defaults (np = players in that server), configurable with `SetRateLimitForRequestType`:
  - Read: 60 + np×40, for standard and ordered stores
  - Write: 60 + np×40 for standard stores, 30 + np×5 for ordered stores
  - List: 5 + np×2
  - Remove: 60 + np×40 for standard stores, 30 + np×5 for ordered stores
  - Servers also get a one-time startup burst. Studio Run mode has separate, possibly lower, static limits, so test rate limits in Team Create. — [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)
- Each of the Set, ordered Set, Get and ordered Get request queues holds 30 requests. Overflow drops requests with codes 301–306. — [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)
- Per-key throughput, across all servers, over 60 s: reads 25 MB/min, writes 4 MB/min. Each request is rounded up to the next KB. — [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)

**Size limits**
- Data store name, key and scope: 50 characters each.
- Value: 4,194,304 characters (serialized).
- Metadata: key name 50 characters, value 250 characters, 300 characters total.
- JSON nesting depth above 400 returns InvalidJson.
- Don't pre-compress data; the platform compresses it. — [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)

**Storage quota**
- Formula: 500 MB + 1 MB × lifetime users (anyone who has joined at least once). It is measured as the compressed size of the latest version of each key. Old versions and deleted keys don't count. Stores deleted with DeleteDataStore count for 30 days. — [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)

**Timeline of changes, 2025–2026**
- April 2025: Roblox announced per-experience access and storage limits for "early 2026". The original storage formula was 100 MB + 1 MB × lifetime players. Fewer than 30 experiences were forecast to exceed it. — [DataStores Access and Storage Updates](https://devforum.roblox.com/t/datastores-access-and-storage-updates/3597255)
- December 4, 2025 update to that post: limits moved from per-server to per-experience, with base values such as 250 + CCU×40 for Get. `RemoveVersionAsync()` was deprecated. — [DataStores Access and Storage Updates](https://devforum.roblox.com/t/datastores-access-and-storage-updates/3597255)
- April 2026 (per a search-result summary of the thread; I did not read the thread itself): Extended Services for Data Stores (paid opt-in for higher limits) went live, and `SetRateLimitForRequestType()` was added to override server-level limits. — [Extended Services for Data Stores is now available](https://devforum.roblox.com/t/extended-services-for-data-stores-is-now-available/4504347)
- July 15, 2026, live July 29, 2026: in-game and Open Cloud budgets were unified, the base became 300, and storage rose from 100 MB to 500 MB. Roblox did not expect existing games to be immediately constrained. Usage is visible in the Creator Dashboard, Data Stores Observability and Data Stores Manager. — [Unifying Data Stores Open Cloud and Game APIs, and Increasing Storage Limits](https://devforum.roblox.com/t/unifying-data-stores-open-cloud-and-game-apis-and-increasing-storage-limits/4739240)
- Creator Hub sends storage notifications at 60%, 80%, 90% and 100% (per a search-result summary of the 2025 thread). — [DataStores Access and Storage Updates](https://devforum.roblox.com/t/datastores-access-and-storage-updates/3597255)

**Caching**
- `GetAsync` caches locally for 4 s. Cached reads don't count against limits. The cache is per data store instance. Pass `DataStoreGetOptions` with `UseCache = false` for a verification read after a write. — [Versioning, listing and caching](https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching)

**Versioning**
- A version backup is made only on the first write to a key in each UTC hour. Later writes in the same hour overwrite it. Backups expire 30 days after being overwritten. The latest version never expires. — [Versioning, listing and caching](https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching)
- Scopes are legacy. New games should use key prefixes such as `User_123/Profile` with ListKeysAsync. — [Versioning, listing and caching](https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching)
- `SetAsync`, `IncrementAsync` and `UpdateAsync` must always pass a metadata value, even when it is unchanged, or the stored value is lost. — [Data stores](https://create.roblox.com/docs/cloud-services/data-stores.md)

**Error codes to handle**
- 101–107: validation errors (empty or long key, bad update return type, unserializable value, too large, bad Min/Max/PageSize). Do not retry these.
- 301–306: queue full. Back off and retry.
- 401/402: DataModel unavailable during shutdown.
- 403: Studio API access not enabled.
- 404: OrderedDataStore not found.
- 501–505: internal or unparseable responses, possible corruption.
- 502: rejected by API Services.
- 509: writes blocked on Personal RCC.
- 511: metadata too large. 512: UserIds array too long. 513: bad UserId or metadata format.
- Named server errors: DatastoreThrottled, KeyThrottled, per-type throttles such as StandardReadExperienceThrottled, InternalServerError (retry with exponential backoff), InvalidTimestamp.
- "Failed writes don't guarantee the write didn't happen": verify with an uncached read. — [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)

**Deprecated or legacy**
- `RemoveVersionAsync` is deprecated. — [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)
- Scopes are legacy. — [Versioning, listing and caching](https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching)
- DataStore2 "is legacy and shouldn't be used for new experiences". — [Best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices)

**Best-practice rules (official)**
- Use a small fixed set of stores and one key per player (for example `User_{UserId}`), with static key patterns built from UserId.
- Keep data that must change atomically in the same key.
- Buffer in memory. Save periodically (the sample uses 180 s, kept shorter than any lock expiry), on leave, on shutdown, and at checkpoints such as purchases.
- Stagger work with jitter. Retry with capped exponential backoff and jitter, in order per key. Don't retry invalid requests.
- Prefer UpdateAsync over SetAsync.
- Shard hot read-mostly keys.
- Rate-limit Open Cloud scripts, because they share the experience budget. — [Best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices)

### Inferences
- Rule for the skill: classify errors as permanent (1xx, 403, 511–513: fix code, don't retry) or transient (3xx, 5xx, throttles: backoff and retry). After a failed write, re-read with `UseCache=false` before deciding what happened.
- Open Cloud tooling (admin panels, migrations, batch jobs) can now starve live servers of budget, so it needs its own rate limiter.
- The 4 MB value limit is rarely the bottleneck. The 4 MB/min per-key write throughput matters only for very large profiles saved often.

### Gaps
- No source says what happens at runtime when an experience exceeds its storage quota (writes blocked or not, grace period). Neither the 2025 nor the 2026 announcement states it.
- I did not read the exact signature and allowed maximums of `SetRateLimitForRequestType`. They come from a search summary of the April 2026 thread, not from the API reference.
- The Extended Services price was not researched.

## Q2. Session locking and libraries

### Takeaway
Session locking (one server owns a player's key at a time) is what prevents cross-server item duplication and stale overwrites. Roblox's own docs only hint at it. The default recommendation for new pure-Luau projects is ProfileStore by loleris: Apache-2.0, on Wally as `lm-loleris/profilestore@1.0.3`, last commit 2025-07-31. Lapis (MIT, Wally `nezuo/lapis@0.3.4`) is a Promise-based alternative with first-class versioned migrations and validation. DataStore2 is legacy per Roblox. Suphi's DataStore Module has been unmaintained since 2023 and has no official Wally package.

### Cited Findings
**Why locking matters**
- ProfileStore's `Steal` option "skips active session locks". It is debugging-only because session locks prevent item duplication. — [ProfileStore API](https://madstudioroblox.github.io/ProfileStore/api/)
- Roblox's own ProcessReceipt sample "does not completely mitigate cross-server data failure scenarios", which is the gap session locking closes. — [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService#ProcessReceipt)
- Roblox best practices ask you to review a third-party module's "ownership, maintenance, and migration path" before adopting it. — [Best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices)

**ProfileStore (successor to ProfileService), recommended**
- License Apache-2.0. GitHub repo MadStudioRoblox/ProfileStore, about 380 stars. Last commit 2025-07-31; the commit before that was 2025-06-18. There are no GitHub releases. — [GitHub](https://github.com/MadStudioRoblox/ProfileStore) (GitHub API)
- Wally: `lm-loleris/profilestore`, version 1.0.3, realm server (from wally.toml and the Wally registry API).
- It is a single ModuleScript and is not meant for leaderboards or global state. — [GitHub](https://github.com/MadStudioRoblox/ProfileStore)
- Constants from the source (`ProfileStore.luau`), all changeable with `ProfileStore.SetConstant`:
  - `AUTO_SAVE_PERIOD` = 300 s
  - `LOAD_REPEAT_PERIOD` = 10 s
  - `FIRST_LOAD_REPEAT` = 5 s
  - `SESSION_STEAL` = 40 s: a waiting server steals the session after this long
  - `ASSUME_DEAD` = 630 s: a lock not updated for this long is treated as belonging to a crashed server
  - `START_SESSION_TIMEOUT` = 120 s
  - Critical state after 5 errors within 120 s
  - `MAX_MESSAGE_QUEUE` = 1000
  - — [ProfileStore.luau](https://github.com/MadStudioRoblox/ProfileStore/blob/main/ProfileStore.luau)
- Locking mechanism:
  - The lock (session token, PlaceId, JobId) lives in the stored value and is written with UpdateAsync.
  - A server that wants the session publishes to MessagingService topic `"PS_"..sessionId` to ask the owner for a final save and release.
  - It uses a per-key update queue, so UpdateAsync calls for the same key never overlap.
  - — [ProfileStore.luau](https://github.com/MadStudioRoblox/ProfileStore/blob/main/ProfileStore.luau)
- BindToClose: sets `ProfileStore.IsClosing = true`, saves every active profile in parallel, and yields until all load and save jobs finish. In mock or no-access mode it returns immediately so Studio closes quickly. — [ProfileStore.luau](https://github.com/MadStudioRoblox/ProfileStore/blob/main/ProfileStore.luau)
- API:
  - `StartSessionAsync(key, {Cancel=fn, Steal=bool})` can return nil; the docs recommend kicking the player.
  - `Profile:Save()` costs one UpdateAsync and is meant for critical moments.
  - `EndSession()` does a final save.
  - Signals: `OnSessionEnd` (also fires on steal), `OnLastSave` (reason Manual, External or Shutdown; may never fire on a crash), `OnSave`.
  - `Reconcile()` fills in fields from the template. `OnOverwrite` fires when stored data has an invalid type.
  - `MessageAsync` is for critical cross-server messages such as gifting paid items. Each message costs one UpdateAsync to send and one on the owning server.
  - `IsCriticalState`/`OnCriticalToggle` report DataStore trouble. `DataStoreState` is one of NotReady, NoInternet, NoAccess, Access.
  - `ProfileStore.Mock` is an in-memory store.
  - `GetAsync(key, version)` and `VersionQuery` support rollback.
  - `Profile.LastSavedData` lets you confirm a purchase was saved.
  - — [ProfileStore API](https://madstudioroblox.github.io/ProfileStore/api/)
- ProfileService (predecessor): Apache-2.0, last push 2024-10-13. It is superseded by ProfileStore. — [GitHub](https://github.com/MadStudioRoblox/ProfileService) (GitHub API)

**Lapis**
- MIT license. GitHub nezuo/lapis, about 83 stars. Last commit 2025-02-12 ("Pass the document's key to migrations"). The latest GitHub tag is v0.3.3 (2024-08-24), but Wally has `nezuo/lapis@0.3.4`, which depends on `evaera/promise` 4.x. — [GitHub](https://github.com/nezuo/lapis) (GitHub API and Wally registry)
- Features: session locking, validation, migrations, retries, throttling that keeps requests within budget, Promise-based API, deep-frozen immutable documents by default, save batching, autosave every 5 min, automatic close of all documents on BindToClose. The README warns it "has not been battle-tested in a large production game yet". — [Lapis README](https://github.com/nezuo/lapis)
- Locking mechanism: a `lockId` GUID is stored in the value. A lock counts as held while `UpdatedTime` is less than `LOCK_EXPIRE` (30 min) old. Saves fail with `SessionLockStolen` if the stored lockId differs. Config defaults: `saveAttempts` 5, `loadAttempts` 20, `loadRetryDelay` 1 s. — [Collection.luau / Config.luau](https://github.com/nezuo/lapis/tree/master/src)
- Dev-dependency for tests: `nezuo/data-store-service-mock` (MIT, last push 2024-11-18). — [GitHub](https://github.com/nezuo/data-store-service-mock) (GitHub API)

**DataStore2 (Kampfkarren)**
- Roblox docs call it "legacy and shouldn't be used for new experiences". — [Best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices)
- No official Wally package exists. The registry has only community ports (stoozey, nidoxs, primary999 and others, all 1.4.x). — Wally registry search API

**Suphi's DataStore Module**
- Distributed as Creator Store asset 11671168253.
- License text: "Permission to use, copy, modify, and/or distribute this software for any purpose with or without fee is hereby granted" (0BSD/ISC-style).
- The latest version in the first post is 1.1 (June 19, 2023). The author does not maintain a GitHub repo.
- Features: session locking, autosave (`SaveInterval`, first post says default 30 s), save/close on BindToClose, `LockAttempts`, optional compression. — [DevForum thread](https://devforum.roblox.com/t/suphis-datastore-module/2425597)
- Locking: the lock lives in MemoryStore with expiry. Docs list `LockInterval` default 60 s and `LockAttempts` default 5. In Studio the MemoryStore is local and resets on restart. — [Docs mirror](https://nametakenbonk.github.io/SuphisDataStoreModule/docs/intro); [DevForum](https://devforum.roblox.com/t/suphis-datastore-module/2425597)
- On Wally there are only unofficial re-uploads, such as `xlanize/suphis-datastore` ("THIS PACKET IS NOT MINE") and `4d3r/datastore`. — Wally registry search API

### Inferences
- Recommendation for the skill: use ProfileStore through Wally (`lm-loleris/profilestore = "1.0.3"` in `[server-dependencies]`). Never write a hand-rolled session lock. Use Lapis when you want Promise style and versioned migrations with a `backwardsCompatible` flag, accepting its smaller user base. Don't start new projects on DataStore2, ProfileService or Suphi's module.
- ProfileStore's "maintenance" is a mature, rarely changing single file: no commits for over a year as of 2026-12. The skill should pin the version and not assume new features.
- Lock-recovery windows differ. ProfileStore steals a held lock after about 40 s and treats a dead server's lock as expired after 630 s. Lapis waits up to 30 min after a crash; load retries (20 attempts) give up much sooner, so the player is kicked and must retry later. This matters for UX after crashes.

### Gaps
- I found no official Roblox Creator Hub page that names a recommended library. Docs only discourage DataStore2.
- Suphi's module may have newer versions announced later in its 300+ reply thread. Only the first post was read.
- I did not verify the exact default of Suphi's `SaveInterval` against its current docs; 30 s seems low.

## Q3. Schema versioning, migrations and default reconciliation

### Takeaway
Store an explicit schema version in the saved value and run ordered migrations on load. Use additive changes plus template reconciliation (ProfileStore `Reconcile`) for new fields. Removals and renames need real migrations, and old servers must not load data written by newer servers.

### Cited Findings
- ProfileStore `Reconcile()` fills missing fields of `Profile.Data` from the template given to `ProfileStore.New()`. The template is deep-copied only for new profiles unless you call `Reconcile()`. — [ProfileStore API](https://madstudioroblox.github.io/ProfileStore/api/)
- Lapis migrations:
  - Migrations are an ordered array of functions (v0→v1, v1→v2, …), and each receives the key since Feb 2025.
  - If a player loads on a new server and then joins an old server, the document fails to load there because its version is ahead. Fix with "Migrate To Latest Update" or by marking migrations `backwardsCompatible = true`.
  - "Generally, additive changes are backwards compatible, while removals are not." Backwards compatibility is transitive.
  - Validation must be lenient for it to work: `t.interface`, not `t.strictInterface`.
  - — [Lapis Migrations](https://github.com/nezuo/lapis/blob/master/docs/Migrations.md)
- Official rule: "Keep migrations compatible with existing data". Treat a failed read differently from a missing record so defaults never overwrite saved progress. — [Data stores best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices) (as summarized in the existing skill)

### Inferences
- Pattern for ProfileStore, which has no built-in versioned migrations: keep `Data.SchemaVersion` and on session start run `for v = data.SchemaVersion + 1, CURRENT do MIGRATIONS[v](data) end`, then `Reconcile()`.
- If `SchemaVersion > CURRENT` (an old server meets newer data), end the session without saving and kick or teleport the player. Never down-convert.
- Migrations must be pure and idempotent, with no yields. Unit-test each migration against fixture saves from every past version.
- Use "Migrate To Latest Update" for any non-additive release.
- Never let reconciliation fill defaults after a failed load: only a successful read that returned nil means "new player".

### Gaps
- No official Roblox doc on schema migration patterns was found beyond the general compatibility rule.

## Q4. Never losing data: retries, BindToClose, crashes, teleports, outages

### Takeaway
Save from memory periodically, on leave, at checkpoints and in BindToClose. All BindToClose callbacks share about 30 s, so saves must run in parallel. A crash loses everything since the last save, so save on purchases and trades. On load failure, deny play (kick or retry screen) rather than run with defaults.

### Cited Findings
- BindToClose callbacks receive `Enum.CloseReason`. The official sample:
  - skips saving in Studio ("avoids writing studio data to production and stalling test session closing")
  - saves each player with UpdateAsync in its own thread
  - yields until all saves finish.
  - — [DataModel:BindToClose](https://create.roblox.com/docs/reference/engine/classes/DataModel#BindToClose)
- The 30-second limit is shared by all bound functions, not 30 s each, and cannot be extended. This comes from community threads quoting older docs; the current reference page I fetched does not state the number. — [DevForum: Some clarity on BindToClose](https://devforum.roblox.com/t/some-clarity-on-gamebindtoclose/1033579); [DevForum: How exactly does it work](https://devforum.roblox.com/t/bindtoclose-how-exactly-does-it-work/4031581)
- 401/402 errors occur when DataModel or LuaWebService is unavailable during shutdown. — [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)
- `OnLastSave` "may never fire if a server crashes". `Profile:Save()` exists to persist critical moments, such as purchases, before a possible crash. — [ProfileStore API](https://madstudioroblox.github.io/ProfileStore/api/)
- ProfileStore treats a crashed server's lock as dead after 630 s of no updates (`ASSUME_DEAD`). Otherwise the waiting server steals after 40 s. — [ProfileStore.luau](https://github.com/MadStudioRoblox/ProfileStore/blob/main/ProfileStore.luau)
- Retries: use capped exponential backoff with jitter and capped attempts, keep them in order per key (a stale retry can overwrite newer data), and account for writes with unknown outcomes. — [Best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices)
- ProfileStore outage signals: `IsCriticalState` and `OnCriticalToggle` (5 errors within 120 s), `DataStoreState`. — [ProfileStore API](https://madstudioroblox.github.io/ProfileStore/api/)
- Lapis load example: on load failure, `player:Kick("Data failed to load.")`. If the player left before load finished, close the document immediately. — [Lapis DeveloperProduct.md](https://github.com/nezuo/lapis/blob/master/docs/DeveloperProduct.md)

### Inferences (rules for the skill)
- Load path:
  - Session start can fail or return nil. Kick with a clear message, or show a retry screen.
  - Never give a player a default profile after a failed read.
  - If the player left during load, end the session right away.
- Teleports between places in the same universe: end the session (final save and release) before or as you call TeleportAsync. The destination's StartSessionAsync waits or retries until the lock is free. With ProfileStore the destination also asks the old server via MessagingService, so a late release costs seconds, not minutes.
- Outages (DataStoreState ~= "Access" or critical state):
  - Deny new sessions (kick, or hold in a lobby).
  - For players already loaded, keep playing in memory and keep retrying saves. Warn them and block paid or trade actions until state recovers.
  - A "read-only/guest mode" is fine only if it never writes. Mark such sessions so nothing saves.
- Studio: return early in BindToClose (ProfileStore already does in mock mode) so tests close fast.

### Gaps
- No primary 2026 Creator Hub statement of the 30 s BindToClose cap was retrieved; the docs fetch did not include it. Treat 30 s as well established but sourced to the forum.
- Server-crash frequency and Roblox's shutdown ordering (PlayerRemoving vs BindToClose) were not researched.

## Q5. Trades and purchases (data side)

### Takeaway
DataStores have no multi-key transactions. Make trades and purchases idempotent by recording an ID inside the same key you mutate, apply the grant in memory, then save immediately. Only return `PurchaseGranted` after the save has succeeded.

### Cited Findings
- Roblox's guidance on ProcessReceipt:
  - Only one handler per server.
  - The receipt is re-sent when the player rejoins.
  - The sample records the PurchaseId with UpdateAsync, skips the grant if the ID is already recorded, and returns NotProcessedYet on DataStore error.
  - Grant handlers must not yield because they run inside an UpdateAsync callback.
  - The sample "does not completely mitigate cross-server data failure scenarios".
  - — [MarketplaceService.ProcessReceipt](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService#ProcessReceipt)
- A newer `BindReceiptHandler` API is documented. It advises UpdateAsync on `TransferRequestId` "to prevent double-granting when the same receipt is delivered to multiple servers", and a deferred receipt is "redelivered to whichever server they're currently in". — [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService#ProcessReceipt)
- Lapis developer-product pattern:
  - Wait for the document to load.
  - If the PurchaseId is already in `recentPurchases` (capped at 100), just save, and return PurchaseGranted only if the save succeeded.
  - Otherwise apply the product (must not yield), append the PurchaseId, save, then return the decision.
  - — [Lapis DeveloperProduct.md](https://github.com/nezuo/lapis/blob/master/docs/DeveloperProduct.md)
- ProfileStore: call `Profile:Save()` at purchase, and use `Profile.LastSavedData` to confirm what was saved. Use `MessageAsync` to grant paid items to an offline player or one on another server. — [ProfileStore API](https://madstudioroblox.github.io/ProfileStore/api/)
- Keep data that must change atomically in the same key. — [Best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices)

### Inferences (rules for the skill)
- Purchases with a session-locked profile:
  - If the profile is not loaded, return NotProcessedYet.
  - If PurchaseId is already in `Data.ReceiptIds` (bounded ring of about 100), return PurchaseGranted only once LastSavedData also has it.
  - Otherwise grant and record in the same mutation, call `Save()`, then return PurchaseGranted.
- Trades between two players: do them only when both profiles are session-locked on the same server, so each server owns both keys. Validate on the server, apply both mutations in one non-yielding step, and save both.
  - If one save fails, the profile lock keeps the in-memory state authoritative and the autosave and final save retry.
  - Write a `TradeId` into both profiles' trade logs so a rollback can be audited.
- Cross-server gifts or trades: use ProfileStore `MessageAsync`, which is idempotent until `processed()` is called. Never use plain MessagingService for anything of value.
- Never grant inside a yielding section, and never grant before the receipt record shares the key with the item.

### Gaps
- I did not fetch the full BindReceiptHandler reference (release date, whether it replaces ProcessReceipt) or the receipt retry window and expiry. Check before writing the purchase section.
- No authoritative source on a two-key atomic trade pattern exists. The rules above are inference from the single-key atomicity rule and session locking.

## Q6. OrderedDataStore and MemoryStoreService

### Takeaway
Use OrderedDataStore only for integer leaderboards. Its write budget per server is much smaller (30 + 5×players). It has no versioning or metadata, so never use it as the source of truth for player data. Use MemoryStore (expiring, at most 45 days) for cross-server, temporary state such as matchmaking queues, locks and live leaderboards, never for persistence.

### Cited Findings
- Ordered stores:
  - Experience budgets are the same as standard stores; GetSorted counts as List (300 + cu×2/min).
  - Per-server write and remove are 30 + np×5/min.
  - MaxValue/MinValue must be integers, and PageSize must be 1–100 (error 106).
  - 404 means the OrderedDataStore was not found (possible corruption).
  - — [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)
- Ordered stores don't support versioning or metadata (`DataStoreKeyInfo` is nil). — [Data stores](https://create.roblox.com/docs/cloud-services/data-stores.md)
- ProfileStore is "not designed (and never will be) for in-game leaderboards or any kind of global state". — [GitHub](https://github.com/MadStudioRoblox/ProfileStore)
- MemoryStore quotas (per experience):
  - Memory: 64 KB + 1.2 KB × users. It drops only after an 8-day traceback.
  - Requests: 1000 + 120 × CCU request units per minute.
  - Per structure: at most 1,000,000 items and 100 MB, 100,000 RU/min.
  - Item value: at most 32 KB.
  - Partitions throttle at about 30,000 RU/min. A sorted map or queue lives on one partition. Hash maps spread across partitions, with about 5,000 write and 15,000 read RU/min per key.
  - Default and maximum expiry: 45 days (3,888,000).
  - RU costs: GetRangeAsync 1 per returned item, hash map UpdateAsync at least 2.
  - When memory is exhausted, only requests that increase memory fail.
  - Calls are server-only (InvalidClientAccess).
  - Best practices: remove processed items, use short expirations, back off exponentially, shard.
  - — [Memory stores](https://create.roblox.com/docs/cloud-services/memory-stores)
- Best practices list memory stores for "temporary, rapidly changing data". They don't add to persistent storage. — [Best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices)

### Inferences
- Leaderboard pattern:
  - Keep the authoritative stat in the player profile.
  - Mirror it to OrderedDataStore at most on leave or every few minutes, not on every change.
  - Read the top N with GetSortedAsync every 60 s or more per server, staggered with jitter.
  - For live or seasonal boards, use a MemoryStore SortedMap with expiry.
- Ordered keys that contain a UserId must be in the RTBF templates (see Q8).

### Gaps
- No ordered-store storage quota was found. Roblox said in 2025 it was "exploring it".
- The MemoryStore page shows no dated changelog, so I could not confirm 2025–2026 MemoryStore changes.

## Q7. Testing data code

### Takeaway
Inject the DataStoreService dependency so tests can use a mock. Use `ProfileStore.Mock` or Lapis's `dataStoreService` config with `nezuo/data-store-service-mock`. Test against real stores only in a separate test universe with Studio API access enabled, never in the production universe.

### Cited Findings
- Studio access is enabled under File > Experience Settings > Security > "Enable Studio Access to API Services". Studio uses the same data stores as the live game, so enable it only on a separate test version. Error 403 means access is not enabled. — [Data stores](https://create.roblox.com/docs/cloud-services/data-stores.md); [Error codes](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)
- Studio Run mode has separate, lower static limits. Test rate limits in Team Create. — [Error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)
- `ProfileStore.Mock` is an in-memory store, isolated from live profiles and discarded on shutdown. In Studio without access, ProfileStore runs in mock mode automatically (`DataStoreState` ~= "Access"). — [ProfileStore API](https://madstudioroblox.github.io/ProfileStore/api/); [ProfileStore.luau](https://github.com/MadStudioRoblox/ProfileStore/blob/main/ProfileStore.luau)
- Lapis config accepts `dataStoreService` for injection. Its own tests use `nezuo/data-store-service-mock` (MIT) and Midori. — [Config.luau](https://github.com/nezuo/lapis/blob/master/src/Config.luau); Wally registry metadata for nezuo/lapis
- Other mocks:
  - `buildthomas/mockdatastoreservice` (Wally 1.0.3), an emulation of DataStoreService for offline testing.
  - mockstore (Codeberg), pure-Luau mocks of DataStoreService and MemoryStoreService for unit tests.
  - — [MockDataStoreService DevForum](https://devforum.roblox.com/t/mockdatastoreservice-seamless-local-development-testing-with-datastores/140654); [mockstore](https://codeberg.org/olgierd/mockstore)
- The Jest Lua README says it "can currently only run inside of Roblox" and asks for help with Lune support. — [jest-lua](https://github.com/jsdotlua/jest-lua) (via search result)
- Developers asked Roblox for a way to simulate outages and throttling. This is a feature request, not a feature. — [DevForum request](https://devforum.roblox.com/t/datastores-ability-to-simulate-errors-outages-and-limit-rates/2224698)

### Inferences
- Testing approach:
  - Run pure logic (migrations, receipt idempotency, trade validation, reconcile) as plain-table unit tests under Lune.
  - Run integration tests in Studio or Roblox (Jest-Lua via run-in-roblox or Open Cloud Luau execution) with an injected mock that can fail on demand: throw on the Nth call, return 301/502, simulate a stolen lock.
- Use a dedicated test universe for each environment (dev, staging) with Studio API access on. Turn Studio API access off on production.

### Gaps
- Whether Jest-Lua runs under Lune as of December 2026 is unconfirmed. Check the jsdotlua/jest-lua issues.
- The licenses of buildthomas MockDataStoreService and mockstore were not checked.

## Q8. GDPR / Right to Erasure

### Takeaway
Roblox sends creators RTBF requests (daily messages listing affected games), and the creator must delete that user's data within 30 days. Since 2026 you can configure up to 100 automated deletion templates with a `{UserId}` token, for standard and ordered keys, in Data Stores Manager or the Configs API. A webhook remains the option for custom schemas. Design keys as `User_{UserId}` so templates can match them.

### Cited Findings
- Verify that data is removed "within 30 days" for each RTBF request in your Roblox messages. — [Data store RTBF](https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten)
- Templates:
  - Up to 100 user data templates, set in the Data Stores Manager (RTBF Deletion tab) or via the Configs API.
  - The `{UserId}` token is case-sensitive.
  - Key templates specify type (STANDARD or ORDERED), store name and key pattern. Scope defaults to `global`.
  - Whole-store templates are STANDARD only.
  - Needs an API key with universe:read and universe:write.
  - MemoryStore and external databases are not covered.
  - — [Data store RTBF](https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten)
- Beta announcement:
  - Deletions are soft deletes.
  - Only stores, keys or scopes that contain the UserId are covered.
  - Roblox always sends the daily RTBF message, whether you use automation or a webhook.
  - Roblox advises automated deletion first and webhooks for custom logic.
  - Developers noted there is no way to list all user IDs that submitted erasure requests.
  - (DevForum post updated April 24, 2026; the docs show last-updated October 2026.)
  - — [Beta: Automated RTBF Processing](https://devforum.roblox.com/t/beta-introducing-automated-rtbf-processing-for-data-stores/4568086)
- Webhook route: [Automate right to erasure](https://create.roblox.com/docs/cloud/webhooks/automate-right-to-erasure.md); [RTBF and creators](https://create.roblox.com/docs/production/publishing/RTBF-and-creators)
- Static key patterns help automated RTBF find player data. — [Best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices)
- `SetAsync` takes a UserIds array (third argument). The docs frame it as help for IP tracking and removal. ProfileStore exposes UserIds on profiles. — [Data stores](https://create.roblox.com/docs/cloud-services/data-stores.md)

### Inferences (rules for the skill)
- Every store keyed by player must use `{prefix}{UserId}` so a template matches it. Don't hash UserIds and don't use usernames.
- Pass the UserIds array on writes; ProfileStore does this via `profile:AddUserId(userId)`.
- Register a template for every per-user key: the profile store, ordered leaderboard keys, and any secondary stores.
- Data embedded inside other players' values (trade logs naming the other party, guild member lists) is not covered by templates. Scrub it through a webhook or Open Cloud job, or don't store other users' IDs long-term.
- Remember the soft delete: the version history of the key will remain as described in Q1, so check whether RTBF removes old versions.

### Gaps
- Whether the automated RTBF feature has left beta by December 2026 is unclear. The docs page does not say "beta"; the DevForum title does.
- Whether soft-deleted data and old versions are fully purged within 30 days was not found.
