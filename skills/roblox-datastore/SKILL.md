---
name: roblox-datastore
description: Implement and review Roblox player-data loading, session ownership, DataStore saves, schema migrations, and failure recovery. Use for ProfileStore integrations, durable progression, or changes to existing stored records.
---

# Roblox DataStore

Use `roblox-development` for the baseline persistence and Studio guidance. Identify the universe, store, scope, key format, schema, adapter version and current write owners before changing storage behavior. Reuse the persistence layer selected by the game.

## Own the session

- Distinguish a successfully loaded missing record, a failed load, a session already owned elsewhere, and a corrupt or unsupported record. Initialize defaults only after a successful determination that the key is absent. Keep the feature unavailable while loading and give the player a retry or reconnect path if loading fails.
- Publish a profile to gameplay only after it is owned and valid for this server. On session loss, immediately stop accepting writes and cancel or fence pending work. Make cleanup idempotent across player departure, shutdown and loss of ownership. Let the existing persistence owner coordinate shutdown. Roblox caps the time available to `BindToClose` callbacks. [DataModel reference](https://create.roblox.com/docs/reference/engine/classes/DataModel#BindToClose)
- Check the exact library's save and session lifecycle. With ProfileStore, `Save()` starts a save and `EndSession()` starts the final save and release; neither yields. Confirm the expected operation in `LastSavedData` or the snapshot passed to `OnAfterSave` (`OnLastSave` fires before the final write, so it proves nothing). Handle teleport failure explicitly. An origin server that has released the session must reacquire a valid profile before accepting new writes, or direct the player through the game's reconnect path. [ProfileStore API](https://madstudioroblox.github.io/ProfileStore/api/)

## Preserve data across versions and failures

- Define a legacy baseline for records with a missing `SchemaVersion`. Run ordered migrations on staged data, validate the result, then reconcile defaults and expose the profile. For an unknown newer schema, keep it out of gameplay and avoid modifying the record. Verify the adapter's close behavior before promising zero writes. Plan how old and new server versions coexist and what a rollback can read.
- Keep `UpdateAsync` transforms repeatable and free of external side effects. Treat a failed write response as an unknown outcome. Use an operation marker and a cache-bypassed verification read when the storage path supports it. Use bounded retries for transient failures and preserve the same intent ID across attempts. [DataStore caching and versioning](https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching)
- A lock on each of two profiles still permits a crash between writes. For multi-key value transfers, define durable intent, replay-safe effects and a recovery or compensation path before enabling the action. Deduplicate redelivered messages in the same durable mutation as their effect. For purchase acknowledgement, use the receipt workflow in `roblox-monetization` when available.
- Budget by request category, key and universe. Estimate combined in-game and Open Cloud load, use the current server request budget for throttling, and pace background jobs. Allow for per-store throttling, and charge `UpdateAsync` to both the read and write budgets. For erasure, check key templates and shared or external records and prevent active sessions and retry jobs from recreating removed data. [DataStore limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits), [erasure templates](https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten)

## Verify persistence

Use fakes for load errors, replay, partial migration, ambiguous writes and session loss. Verify real adapter behavior in a separate test universe with known store names and scopes. Test representative old and future-version records, failed teleport recovery if used, and restarts around any operation that can grant or remove value.

Append one Decisions log row in `.workflow/STATE.md` for each decision or change worth remembering, with the date, who, skill name, what changed, why, and files touched. Skip formatting and routine reruns.
