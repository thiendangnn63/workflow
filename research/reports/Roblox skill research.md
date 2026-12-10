# Define eight Roblox agent skills for December 2026

The eight new skills should be narrow, rule-first add-ons to the existing global `roblox-development` skill. That skill already covers server authority, remote validation basics, DataStore basics, Studio test modes and profilers, so the new skills should link to it and not repeat it. Their job is to add what it lacks: a pure-Luau toolchain (Rojo, Wally, Selene, StyLua, luau-lsp, Lune, Jest), a project layout and bootstrap order, headless engine tests, receipt handling, UI scaling and input, performance budgets, and release and compliance steps. Five 2025–2026 platform changes drive most of the rules:
- **Server Authority** reached full release on 2026-07-09 and switches on several engine features at once.
- The **Input Action System** reached full release on 2026-06-11, and ContextActionService is planned for deprecation.
- **BindReceiptHandler** plus the Robux Transfers API replaced cross-game sales in May 2026.
- **DataStore budgets are now shared with Open Cloud** (2026-07-29).
- **Official Roblox packages** (`roblox/jest`, `roblox/react`) now ship on Wally. This makes the community `jsdotlua/*` scope obsolete.

Testing should run in three tiers: Lune specs for pure logic, Jest Roblox for engine behaviour run headlessly, and a human playtest for feel, multi-client play and devices. Agents must never create products, set prices, spend real Robux, or publish a place live. Those actions, and the Server Authority switch, stay with the human.

## How the skills split the work with the existing skill

The global skill at `C:/Users/PC/.claude/skills/roblox-development/SKILL.md` already covers several areas:
- A four-step workflow: find the Studio target, trace input to server to replication to persistence, test real behaviour, report.
- `programming.md` covers remote validation, RemoteEvent vs RemoteFunction vs UnreliableRemoteEvent, streaming, network ownership, `--!strict`, injected clocks and RNG, op IDs, `UpdateAsync`, and the rule that a failed read is not a missing record.
- `studio.md` covers Rojo vs Script Sync, test modes, profilers and LuauHeap.

**It has nothing on Lune, Jest, Open Cloud Luau Execution, publishing, UI scaling or concrete performance budgets.** Each new skill should therefore open with "builds on roblox-development; read it first" and contain only the deltas below. All eight assume the same toolchain, pinned in `rokit.toml`, and the same fast gate, `lune run check`.

The 2025–2026 Luau changes that every skill relies on:
- **Require-by-string** shipped on 2025-01-22 ([DevForum](https://devforum.roblox.com/t/introducing-require-by-string/3405078)). `@self` was added in May 2025 and `@game` in January 2026.
- **`.config` aliases** arrived only on 2026-12-07 ([DevForum](https://devforum.roblox.com/t/require-by-string-aliases-now-available/5022154), [RFC](https://rfcs.luau.org/config-luauconfig.html)). Lune 0.11.2 still reads `.luaurc` and does not support `@game`.
- The **New Type Solver** went GA on 2025-11-20, but strict places are opted out by default ([DevForum](https://devforum.roblox.com/t/general-release-luau%E2%80%99s-new-type-solver/4084991)).

The rule that follows: use `./` and `@self` inside a feature, use instance requires or `@game` in glue code, and **do not depend on `.config` aliases yet**.

## What each skill must contain

### architecture

**Rules:**
- Layout: `src/server` maps to ServerScriptService, `src/client` to StarterPlayerScripts, `src/shared` to ReplicatedStorage, plus `Packages`. Use one entry Script and one entry LocalScript, and give each feature a `Features/<Name>/init.luau`. This matches Roblox's Plant reference project ([Roblox docs](https://create.roblox.com/docs/resources/plant-reference-project)).
- Bootstrap: sort `GetChildren()`, require each feature **without pcall** so a broken module fails loudly, call every `init` (it must not yield), then `task.spawn` each `start`.
- Per-player hooks must also loop over players already in the game.
- Types are exported by the module that owns them, and features use direct typed requires. Slime Factory's silent string-registry pattern is an anti-pattern ([repo](https://github.com/DLinacre/slime-factory-tycoon/blob/67dae480587a2960554e822cdb547716736f4a9b/default.project.json)).
- For testability, split each feature into a pure `Logic.luau` and an adapter `init.luau`, and inject `now`, `rng` and `store` ([SkyRally](https://github.com/retrospec13/skyrally-public/tree/4e1a95797d6f7a207ec57c901d6961643252fec9), [Halo & Horns CommandBus](https://github.com/sploithunter/HaloAndHorns/blob/2bb20c925ef15faa3de9cfcfb6f879ca8ddcc976/src/Shared/API/CommandBus.lua)).
- In CI, generate the sourcemap with `rojo sourcemap default.project.json -o sourcemap.json`, then run `luau-lsp analyze --platform roblox --sourcemap sourcemap.json --base-luaurc .luaurc --ignore "Packages/**" src` ([luau-lsp](https://github.com/JohnnyMorganz/luau-lsp)). Run `wally-package-types` after `wally install`.

**Libraries:**

| Library | License | Version / status |
|---|---|---|
| Plain ModuleScripts (default) | n/a | Knit's own archival note recommends them ([ARCHIVAL.md](https://github.com/Sleitnick/Knit/blob/main/ARCHIVAL.md)) |
| Knit | MIT | archived 2024-07-31, do not use ([DevForum](https://devforum.roblox.com/t/is-the-knit-framework-still-reliable/3386821)) |
| RbxUtil (Trove, Signal) | MIT | maintained |
| Jecs (ECS) | MIT | 1.0.15, 2026-12-02, active |
| Matter (ECS) | MIT | archived |
| Prvd 'M Wrong | MPL-2.0 | alpha, avoid |
| luau-lsp | MIT | 1.70.1, active |

**Changes since 2025:**
- Rojo 7.6.1 (2025-11-07) added JSONC and gitignores `sourcemap.json`.
- Rojo 7.7.0 (2026-07-02) added `syncback`/`syncbackRules`, negated `globIgnorePaths`, `init.plugin.luau` and `serveAllowedHosts`.
- Rojo 7.7.1 (2026-10-02) fixed Windows `\\?\` paths ([releases](https://github.com/rojo-rbx/rojo/releases)).

**Common mistakes:** reaching for Knit, `require` inside pcall, yielding in `init`, missing players who joined before the hook was connected, and putting game:GetService at the top of a module that Lune must load.

**Gaps:** editor and luau-lsp support for `.config` aliases is unverified, and the exact flag that opts strict places into the new solver was not found.

**Test prompt:** "Add a `Coins` feature with a pure `Logic.luau` and an adapter `init.luau`, wire it into the bootstrap, and prove with a Lune spec that `Logic.award` is deterministic given injected `now` and `rng`; `lune run check` must pass."

### networking

**Rules:**
- **Ban `InvokeClient`**, because it can yield forever.
- Expect about 500 requests per second per client per remote type ([RemoteEvent](https://create.roblox.com/docs/reference/engine/classes/RemoteEvent.md)).
- Keep UnreliableRemoteEvent payloads well under 900 bytes. The current docs say payloads over 1000 bytes are dropped, older docs said 900 ([UnreliableRemoteEvent](https://create.roblox.com/docs/reference/engine/classes/UnreliableRemoteEvent.md)).
- Every handler runs in this fixed order: actor, rate limit, shape, resolve IDs, state checks, then mutate and replicate. Do not create generic "do anything" remotes.
- Shape checks must reject NaN and infinity with `math.isfinite`, check `utf8.len` on strings, and check `IsDescendantOf` on instances. Remember that functions arrive as nil, mixed-key tables break, and metatables are lost ([client-server boundary](https://create.roblox.com/docs/scripting/security/client-server-boundary)).
- ProximityPrompt has a server distance check only on `Triggered`, and prompts can still be exploited while `Enabled` is false. ClickDetector has no server checks at all.
- `PromptProductPurchaseFinished` can be spoofed by the client.
- Use a token-bucket limiter per player and clear it on `PlayerRemoving`.
- **Always write code that assumes Deferred signals**, whatever the place setting.

**Libraries:**

| Library | License / version | Status |
|---|---|---|
| Plain remotes plus a small Net helper (default) | n/a | |
| Blink | MIT 0.18.9 | active, IDL code generation ([repo](https://github.com/1Axen/blink)) |
| Zap | MIT 0.6.29 | active ([repo](https://github.com/red-blox/zap)) |
| t | MIT 3.1.1 | may not reject NaN on its own ([repo](https://github.com/osyrisrblx/t)) |
| Squash | MIT 5.0.0 | serialization |
| Red | | archived ([repo](https://github.com/red-blox/red)) |
| BridgeNet2 | | superseded |
| ByteNet | | slow |
| Packet | no license | vulnerabilities reported, avoid |

**Changes since 2025:**
- Server Authority full release on 2026-07-09 (see the reconciliation section).
- The Network Simulator reached full release ([DevForum](https://devforum.roblox.com/t/full-release-new-device-simulator-toolbar-and-network-simulator/4861695/1)).
- The improved physics replication rollout was rolled back ([DevForum](https://devforum.roblox.com/t/heads-up-upcoming-rollout-of-improved-physics-replication/4618365)).
- Streaming and network ownership guidance is unchanged ([streaming](https://create.roblox.com/docs/workspace/streaming), [ownership](https://create.roblox.com/docs/physics/network-ownership)).

**Common mistakes:** trusting client positions or prices, validating with `t` alone and letting NaN through, forgetting to clean up the limiter, and assuming signals fire immediately.

**Gaps:** the exact unreliable payload limit (900 vs 1000 bytes), and whether NaN is rejected by `t.number` in 3.1.1.

**Test prompt:** "Add a `RequestPlaceBlock(position, blockId)` remote through the Net helper with validator and rate limit; write Lune specs that reject NaN, infinity, out-of-range distance, unknown blockId and the 11th call in one second."

### datastore

**Rules:**
- Use ProfileStore for session-locked player data.
- **Never fall back to defaults after a failed load**: kick the player instead.
- Treat a failed write as "maybe written" and verify it with a `UseCache=false` read ([error codes and limits](https://create.roblox.com/docs/cloud-services/data-stores/error-codes-and-limits)).
- Migrations: store a `SchemaVersion`, run pure migrations in order, then Reconcile. If the stored version is newer than the code, kick the player without saving.
- Save in `BindToClose` ([DataModel](https://create.roblox.com/docs/reference/engine/classes/DataModel#BindToClose)) and end the session before a teleport.
- OrderedDataStore holds integers only. Check MemoryStore quotas before using it ([memory stores](https://create.roblox.com/docs/cloud-services/memory-stores)).
- Budget against these numbers:
  - Experience-wide: reads 300 + 40 × concurrent users per minute, writes 300 + 20 × CCU, **now shared with Open Cloud calls**.
  - Per server: 60 + 40 × players.
  - Per key: 4 MB per minute of writes.
  - Values up to 4,194,304 characters; keys up to 50 characters.
- Honour right-to-be-forgotten requests within 30 days, using `{UserId}` key templates and the UserIds array ([RTBF](https://create.roblox.com/docs/cloud-services/data-stores/right-to-be-forgotten)).
- **Test against a separate test universe.** Studio with API access shares the live stores, and so does Open Cloud Luau Execution.

**Libraries:**

| Library | License | Version / status |
|---|---|---|
| ProfileStore (default) | Apache-2.0 | `lm-loleris/profilestore` 1.0.3 under `[server-dependencies]`, last commit 2025-07-31, AUTO_SAVE 300 s ([repo](https://github.com/MadStudioRoblox/ProfileStore), [API](https://madstudioroblox.github.io/ProfileStore/api/)) |
| Lapis (alternative) | MIT | 0.3.4, built-in migrations ([repo](https://github.com/nezuo/lapis)) |
| `nezuo/data-store-service-mock` | | for engine tests |
| DataStore2 | | legacy |
| Suphi's DataStore module | | unmaintained |

**Changes since 2025:**
- Storage and access updates in April 2025 ([DevForum](https://devforum.roblox.com/t/datastores-access-and-storage-updates/3597255)).
- Extended Services ([DevForum](https://devforum.roblox.com/t/extended-services-for-data-stores-is-now-available/4504347)).
- Open Cloud and game APIs unified, sharing one budget, from 2026-07-29 ([DevForum](https://devforum.roblox.com/t/unifying-data-stores-open-cloud-and-game-apis-and-increasing-storage-limits/4739240)).
- Caching and versioning behaviour is documented in [versioning, listing and caching](https://create.roblox.com/docs/cloud-services/data-stores/versioning-listing-and-caching) and [best practices](https://create.roblox.com/docs/cloud-services/data-stores/best-practices).

**Common mistakes:** loading defaults on error, `SetAsync` on player data, CI jobs that silently burn the shared budget, and testing in a live universe.

**Gaps:** there is still no official way to simulate DataStore outages or throttling ([feature request](https://devforum.roblox.com/t/datastores-ability-to-simulate-errors-outages-and-limit-rates/2224698)), and ProfileStore has had no commits since July 2025.

**Test prompt:** "Add `SchemaVersion` 2 that renames `gold` to `coins`; write Lune specs for the migration chain and the 'stored version newer than code' kick path, and a Jest spec using the DataStore mock that proves a failed load never saves defaults."

### ui

**Rules:**
- Size with Scale plus constraints, and keep `UITextSizeConstraint` minimum at 9 or more. Constraints override UIListLayout sizing ([size modifiers](https://create.roblox.com/docs/en-us/ui/size-modifiers)).
- Keep `ScreenInsets = CoreUISafeInsets` ([ScreenInsets](https://create.roblox.com/docs/reference/engine/enums/ScreenInsets.md)). **Never hard-code the top bar**: read `GuiService.TopbarInset`, which changed with the October 2024 redesign to 44 px icons ([DevForum](https://devforum.roblox.com/t/updated-experience-controls-now-live/3215981)).
- Touch targets must be at least 44 px.
- `ResetOnSpawn` only works on direct StarterGui children ([on-screen containers](https://create.roblox.com/docs/en-us/ui/on-screen-containers.md)).
- For console, detect the device with `ViewportDisplaySize`, not `IsTenFootInterface` ([console guidelines](https://create.roblox.com/docs/production/publishing/console-guidelines.md)).
- Input: switch on `UserInputService.PreferredInput` and its change signal ([input](https://create.roblox.com/docs/en-us/input)). Use the Input Action System with one InputContext per UI mode and a Sink context for modals ([IAS docs](https://create.roblox.com/docs/input/input-action-system.md)).
- Gamepad: set `SelectedObject` when a menu opens and trap focus in modals with a SelectionGroup set to Stop ([GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService.md), [GuiBase2d](https://create.roblox.com/docs/reference/engine/classes/GuiBase2d.md)). Show glyphs via InputActionLabel or `GetImageForKeyCode`.
- Theme: keep one Theme source using UI Styling, with no hard-coded Color3 ([styling](https://create.roblox.com/docs/ui/styling.md)).
- Accessibility: respect `PreferredTextSize`, which TextScaled ignores (so prefer AutomaticSize), plus `PreferredTransparency` and `ReducedMotionEnabled`. Never use colour as the only signal ([accessibility](https://create.roblox.com/docs/production/publishing/accessibility.md)).
- Localization: keep AutoLocalize on, which covers 18 languages, and bake no text into images ([automatic translations](https://create.roblox.com/docs/production/localization/automatic-translations.md)).
- Watch these primitives:
  - CanvasGroup costs memory and renders blank over its size cap ([CanvasGroup](https://create.roblox.com/docs/reference/engine/classes/CanvasGroup.md)).
  - Use UIStroke `StrokeSizingMode` ([UIStroke](https://create.roblox.com/docs/reference/engine/classes/UIStroke.md)).
  - Use UIDragDetector, not `Draggable`.
  - Use Flex for layouts ([DevForum](https://devforum.roblox.com/t/flex-features-for-uilistlayout-client-release/3096190)).

**Libraries:**

| Library | Package / version | License | Status |
|---|---|---|---|
| React Luau (default) | `roblox/react` and `roblox/react-roblox` 17.3.14 (2026-12-09), first Wally publish 2026-06-30 | MIT | active ([repo](https://github.com/Roblox/react-lua)) |
| Vide (alternative) | 0.4.1 | MIT | active |
| `roblox/react-test-renderer` | | | for Jest UI tests |
| React Testing Library Lua | via Rotriever, not Wally | | ([repo](https://github.com/Roblox/react-testing-library-lua)) |
| `jsdotlua/react` | 17.2.1 | | superseded |
| Fusion | 0.3 | | stalled; agents tend to emit 0.2 syntax |
| Roact | | | archived |

**Pick exactly one framework per project.**

**Changes since 2025:**
- UI Styling full release 2026-01-20 ([DevForum](https://devforum.roblox.com/t/full-release-ui-styling-is-officially-released/4275082)).
- StyleQuery in May 2026 ([DevForum](https://devforum.roblox.com/t/full-release-stylequery-more-styling-features/4566519)) and Styling Transitions in July 2026.
- Input Action System full release 2026-06-11 ([DevForum](https://devforum.roblox.com/t/full-release-input-action-system-ias-newly-converted-player-scripts/4678416)).
- ContextActionService is planned for deprecation ([CAS](https://create.roblox.com/docs/reference/engine/classes/ContextActionService.md)).
- `PlayerScriptsUseInputActionSystem` becomes default-on in early 2027, and legacy player scripts are removed in mid 2027. **Forks of PlayerModule may break.**

**Common mistakes:** pixel sizes, a hard-coded 36 px top bar, TextScaled everywhere, new ContextActionService code, no gamepad selection, and mixing React scopes.

**Gaps:** no headless tool can check layout on real devices. Device Simulator profiles, gamepad reachability, the largest text size and a German-length pass stay human checks.

**Test prompt:** "Build a shop modal in React Luau that opens with an InputAction, traps gamepad focus, respects TopbarInset and PreferredTextSize; add a react-test-renderer Jest spec that asserts the item list renders from props and the close action fires."

### testing

**Rules — three tiers:**
1. **Lune 0.11.2** for pure modules ([releases](https://github.com/lune-org/lune/releases)). Use 0.11.1 or later, which fixes RUSTSEC-2026-0382 ([changelog](https://github.com/lune-org/lune/blob/main/CHANGELOG.md)). Specs are named `*.lune.spec.luau` and run through a roughly 30-line custom runner at `.lune/test.luau` that discovers specs, pcalls each test and calls `process.exit(1)` on failure. Pure modules have no top-level `game:GetService` and no Wally requires ([Lune modules](https://lune-org.github.io/docs/the-book/7-modules)). `@lune/roblox` reads and writes place files but cannot run scripts, and jest-lua cannot run on Lune ([jest-lua](https://github.com/jsdotlua/jest-lua)).
2. **Jest Roblox** for engine tests ([repo](https://github.com/Roblox/jest-roblox), MIT, last push 2026-12-08):
   - Install `roblox/jest` and `roblox/jest-globals` **pinned exactly at `=3.21.0`** under dev-dependencies ([Wally index](https://github.com/UpliftGames/wally-index/blob/main/roblox/jest)).
   - Put specs in `__tests__/*.spec.luau` and set `jest.config` to `testMatch={"**/*.spec"}` and `testPathIgnorePatterns={"/_Index/"}`.
   - Require every global explicitly from JestGlobals.
   - Use a separate `test.project.json` with DevPackages and `LoadStringEnabled=true`.
   - The entry script calls `runCLI(root, {verbose=false, ci=false}, {root}):awaitStatus()` and **must `error()` on failure** ([getting started](https://github.com/Roblox/jest-roblox/blob/master/docs/docs/GettingStarted.md), [runner reference](https://github.com/Roblox/jest-roblox/blob/master/scripts/lib/testRunner.luau)).
3. **Human playtest** for feel, multi-client replication, physics and devices. No headless multi-client tool exists.

Design for testability: a pure `decide` module plus a thin effect layer, and fakes in preference to `spyOn`.

**Libraries and tools:**

| Tool | License | Version | Notes |
|---|---|---|---|
| Lune | MPL-2.0 | 0.11.2 (2026-11-30) | |
| `roblox/jest`, `roblox/jest-globals` | MIT | 3.21.0 | |
| jest-roblox-cli (`@isentinel/jest-roblox`) | MIT | 0.4.12 (2026-11-06) | single maintainer ([repo](https://github.com/christopher-buss/jest-roblox-cli)) |
| rocale-cli | MIT | 0.1.3 (2026-04-13) | ([repo](https://github.com/Roblox/rocale-cli)) |
| frktest | MIT | 0.0.4 | single author; prefer the custom runner |
| run-in-roblox | | last release 2020 | avoid; injects a plugin into every Studio ([PR](https://github.com/rojo-rbx/run-in-roblox/pull/34)) |
| TestEZ | | archived | avoid ([repo](https://github.com/Roblox/testez)) |

**Changes since 2025** ([Jest changelog](https://github.com/Roblox/jest-roblox/blob/master/CHANGELOG.md)):
- Jest 3.15.0 added rocale-cli and require-by-string support.
- 3.20.0 (2026-07-30) was the first Wally release.
- 3.21.0 (2026-11-09) resolves string requires through `ScriptService:ResolveModulePath`, including `.config` aliases.
- Lune 0.10.5 added `registerService` and `implementMethod`.
- The Rust Studio MCP server was archived on 2026-04-03 ([release](https://github.com/Roblox/studio-rust-mcp-server/releases/tag/END)). The built-in Studio MCP (`cmd.exe /c %LOCALAPPDATA%\Roblox\mcp.bat`) replaces it ([docs](https://create.roblox.com/docs/studio/mcp)).

**Common mistakes:** caret version ranges on Jest, using implicit globals, an entry script that exits 0 on failure, mixing Lune and Jest spec names, and engine tests that touch live DataStores.

**Gaps:** jest-roblox-cli has one maintainer and never retries on HTTP 429, and there is no automated multi-client tier.

**Test prompt:** "Add a failing Jest spec for `Inventory:add` overflow, run `jest-roblox --backend studio-cli`, confirm exit code 1 with agent-formatted output, fix the code, and confirm exit code 0 plus a green `lune run check`."

### monetization

**Rules:**
- One `Receipts` module owns every receipt (see the reconciliation section).
- The grant function returns a boolean, and **the handler checks that value, not just pcall success**. The official sample only checks pcall success, which is a bug ([developer products](https://create.roblox.com/docs/production/monetization/developer-products)).
- Roblox keeps no per-user receipt history, so dedupe on `PurchaseId` in your own data.
- Passes:
  - Since 2026-12-02 passes can have free trials, and `UserOwnsGamePassAsync` returns true during a trial. **Use `GetPassOwnershipAsync(...).Owned` before any permanent grant** ([game passes](https://create.roblox.com/docs/production/monetization/game-passes)).
  - Never persist pass ownership in your own data.
- Never hard-code prices: read them from `GetProductInfoAsync`, and use `receipt.CurrencySpent` for analytics, because regional pricing exists ([regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing)).
- Product IDs live in one config module.
- Paid random items must be gated through PolicyService ([paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items), [PolicyService](https://create.roblox.com/docs/reference/engine/classes/PolicyService.md)).
- Log economy events ([economy events](https://create.roblox.com/docs/production/analytics/economy-events)).
- **Agents never create products, set prices or run real-Robux tests.**

**Libraries:** ProfileStore's dev-product pattern ([docs](https://madstudioroblox.github.io/ProfileStore/devproducts/)):
- A PurchaseIdCache capped at 100 entries.
- Grant inside pcall, then Save, then wait until `LastSavedData` contains the purchase, and only then return PurchaseGranted.

**Changes since 2025:**
- Cross-game sales of passes and products were disabled in May 2026 and the Transfers API introduced ([DevForum](https://devforum.roblox.com/t/disabling-cross-game-sales-of-passes-and-dev-products-and-introducing-the-transfers-api/4618396)).
- Robux Transfers allow 10–500 Robux, with receipts on `Enum.ReceiptType.RobuxTransferSender` and `RobuxTransferReceiver`, deduped on `TransferRequestId` ([transfers](https://create.roblox.com/docs/production/monetization/robux-transfers)).
- `MarketplaceService:BindReceiptHandler(receiptType, handler, filter?)` returns `Enum.ReceiptDecision`. Bound handlers take precedence over ProcessReceipt ([MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService)).
- Pass free trials (December 2026).
- Roblox Plus ([DevForum](https://devforum.roblox.com/t/introducing-roblox-plus/4567894)).
- The DevEx rate is 0.0038 USD per Robux ([BusinessWire](https://www.businesswire.com/news/home/20250905587466/en)).
- Subscriptions, Creator Rewards and rewarded video ads ([subscriptions](https://create.roblox.com/docs/production/monetization/subscriptions), [Creator Rewards](https://create.roblox.com/docs/production/monetization/premium-payouts), [rewarded ads](https://create.roblox.com/docs/production/promotion/rewarded-video-ads)).

**Common mistakes:**
- More than one ProcessReceipt.
- Granting before the save is confirmed.
- Trusting `PromptProductPurchaseFinished`.
- Treating a trial as ownership.
- Expecting Team Test to call ProcessReceipt, which it does not ([DevForum](https://devforum.roblox.com/t/marketplaceserviceprocessreceipt-is-not-called-in-team-test/3983692)).
- Forgetting that the external test mode costs real Robux ([DevForum](https://devforum.roblox.com/t/fix-the-processreceipt-needs-a-fix-banner-and-sell-your-products-outside-your-game/4910527)).

**Gaps:** how rewarded-ad receipts route under BindReceiptHandler is unverified. Check that the `Enum.ReceiptType` members exist in the engine before shipping.

**Test prompt:** "Implement a 100-coin developer product through the Receipts module; write Lune specs proving the same PurchaseId twice grants once, a failed save returns NotProcessedYet, and an unknown product ID returns NotProcessedYet."

### performance

**Rules:**
- **Measure before and after with the MicroProfiler** (Ctrl+F6). On mobile, open `<ip>:1338`; dumps go to `%LOCALAPPDATA%\Roblox\logs`. Server captures are at most 60 frames with a 4 s delay. In the frame view, orange is scripts, blue is rendering, and red means waiting on the GPU for more than 2.5 ms ([MicroProfiler](https://create.roblox.com/docs/performance-optimization/microprofiler)).
- Use the Script Profiler's JSON export for diffs ([Script Profiler](https://create.roblox.com/docs/studio/optimization/scriptprofiler), [identify issues](https://create.roblox.com/docs/performance-optimization/identify)).
- Budgets ([improve](https://create.roblox.com/docs/performance-optimization/improve), [hardware testing](https://create.roblox.com/docs/performance-optimization/test-on-hardware)):
  - 16.67 ms per frame; the server heartbeat is capped at 60.
  - Server memory is 6.25 GiB + 100 MiB per peak player; stay below 50% of it.
  - Crash rate below 2–3%.
  - Textures at most 512² (minor ones 256²).
  - About 60% of Android players have 2–4 GB RAM, so run 10–15 minute thermal tests on low-end Android.
- Streaming ([streaming](https://create.roblox.com/docs/workspace/streaming)):
  - Choose Opportunistic, Improved or PauseOutsideLoadedArea deliberately; start from Min 64 and Target 1024.
  - Streamed-out instances are parented to nil, not destroyed.
  - Pick ModelStreamingMode (Atomic, Persistent, PersistentPerPlayer) per model.
  - Find client objects through CollectionService signals, never through `workspace.X.Part` paths.
  - SLIM ([SLIM](https://create.roblox.com/docs/workspace/streaming/slim)).
- Native code generation is supported on the server and, among clients, only on Android, and Studio may not match the live client. **No blanket `--!native`** ([native code gen](https://create.roblox.com/docs/luau/native-code-gen)).
- Luau: keep object shapes uniform, use `table.create`, fastcall builtins and the `vector` type ([Luau performance](https://luau.org/performance)).
- Parallel Luau follows serial setup, then parallel compute, then serial commit ([multithreading](https://create.roblox.com/docs/scripting/multithreading)).
- Physics: anchor static parts, set CanCollide, CanTouch and CanQuery false on decoration, use Box or Hull collision fidelity, and trim unused Humanoid states.
- Leaks: disconnect connections, clear per-player tables, set `PlayerCharacterDestroyBehavior`, and check LuauHeap.
- The Studio MCP has 33 tools and none for profiling. An agent can sample timings with `execute_luau` plus `get_console_output` but must not claim profiler-grade numbers.

**Libraries:** none needed beyond Trove-style cleanup from RbxUtil.

**Changes since 2025:**
- Unified Lighting replaces `Lighting.Technology`. The cheapest setup is LightingStyle Soft with `PrioritizeLightingQuality` false ([DevForum](https://devforum.roblox.com/t/let-there-be-unified-light-unified-lighting-is-fully-live/3401512)).
- WebGPU Web Play shipped on 2026-11-19 ([DevForum](https://devforum.roblox.com/t/sharper-web-play-rendering-with-webgpu/4996719)).
- A February 2026 client FPS regression was reported ([DevForum](https://devforum.roblox.com/t/horrendous-performance-after-the-latest-client-update/4312393)).
- Announced for late 2026 but not confirmed as shipped: a 500-stud minimum draw distance and new collision-geometry generation ([RDC26](https://devforum.roblox.com/t/rdc26-what-we-announced/4865880)), and a new physics solver that slipped to late 2026 ([roadmap](https://devforum.roblox.com/t/creator-roadmap-2026-spring-update/4625473)).

**Common mistakes:** optimizing without a capture, blanket native mode, indexing streamed parts by path, leaving decoration collidable, and leaked per-player connections.

**Gaps:** there are no official draw-call, triangle or bandwidth budgets, and the late-2026 rendering and physics items may already have changed behaviour.

**Test prompt:** "The server heartbeat drops below 45 with 30 bots; capture a MicroProfiler server dump, identify the top script label, fix it, and report before/after ms with the capture paths."

### release

**Rules:**
- The first publish of a place must be done in Studio. After that, agents may upload through Open Cloud: `PATCH https://apis.roblox.com/assets/v1/assets/{placeId}` with **`published:false` by default**, which needs the `universe-places:write` scope. `published:true` needs `universe:publish` and **stays a human action**. The key must be user-owned, and the call is async, so poll the returned operation. Uploads do not update EditableImage, EditableMesh, PartOperation, SurfaceAppearance or BaseWrap ([place publishing](https://create.roblox.com/docs/cloud/guides/usage-place-publishing)).
- Limits: place files up to 100 MB, up to 5 new games per day, up to 10 early testers ([publish](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places)).
- Content maturity ([content maturity](https://create.roblox.com/docs/production/promotion/content-maturity)):
  - Labels: Minimal, Mild, Moderate, Content May Vary, Restricted.
  - Unrated games have restricted playability. Answering No to the content-rating question when going public yields "Content May Vary" and a 16+ audience.
  - Feature floors: generative-AI chat requires 18+; social hangouts require 16+.
  - **Re-submit the questionnaire whenever an update changes an answer.**
- Releasing updates: restart outdated servers with a 1–60 minute bleed-off, handle `ServerRestartScheduled`, and put risky content behind a config flag. Restoring an old version from history does not publish it ([update games](https://create.roblox.com/docs/projects/update-games.md), [version history](https://create.roblox.com/docs/projects/version-history.md)).
- Settings to review: Studio API access, third-party sales and cross-game teleports ([DevForum](https://devforum.roblox.com/t/introducing-two-game-security-settings-third-party-sales-cross-game-teleports/674209/1), [settings](https://create.roblox.com/docs/studio/experience-settings.md)).
- Store assets: icon at least 512², thumbnails 1920×1080 (up to 10, with 2–5 active for Home), at most 3 videos per month ([icons](https://create.roblox.com/docs/production/publishing/experience-icons), [thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails), [discovery](https://create.roblox.com/docs/discovery)).
- Analytics: custom events are server-only, work only in published games, and arrive with about 24 h latency ([custom events](https://create.roblox.com/docs/production/analytics/custom-events), [analytics](https://create.roblox.com/docs/production/analytics)).
- Changing the private-server price cancels existing subscriptions ([private servers](https://create.roblox.com/docs/production/monetization/private-servers)).
- Audio needs to be cleared for use ([audio assets](https://create.roblox.com/docs/audio/assets.md), [Community Standards](https://about.roblox.com/community-standards)).

**Libraries:** none. Use Open Cloud plus a small Lune or PowerShell script that polls the operation.

**Changes since 2025:**
- The docs now say "game" instead of "experience".
- New publishing requirements and an evaluation process took effect on 2026-05-19 ([DevForum](https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166)):
  - A 16+ audience needs an age check and an account at least 2 days old.
  - An all-ages audience needs ID or FAE, 2FA, Plus for 2 months or a 1,000 Robux fee, and an evaluation.
- Kids/Select launched globally ([docs](https://create.roblox.com/docs/production/publishing/kids-and-select), [DevForum](https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717)). The IARC transition is under way, with an Australian Kids/Select deadline of 2027-01-26.
- DevEx: 30k Robux minimum at 0.0038 ([DevEx](https://create.roblox.com/docs/production/monetization/developer-exchange)).

**Common mistakes:** an agent publishing live, stale questionnaire answers after adding chat or AI features, hot-fixing without a flag, assuming a restore is a rollback, and leaving Studio API access on in production.

**Gaps:**
- The notes give **conflicting thresholds**: the HEP threshold appears as 100, 500 and 25, and the expedited-review threshold as 50k and 100k. The skill must tell agents to read the live docs rather than state a number.
- The "Configs" product for remote flags and the latest Terms of Use revision are unverified.

**Test prompt:** "Prepare a release: run `lune run check` and the engine tests, upload the built place via Open Cloud with `published:false`, poll the operation to completion, and produce a checklist of the human steps (publish, questionnaire delta, server restart window)."

## Reconciling overlaps and conflicts between skills

**Receipts: one owner, two entry points, one core.** The monetization notes say BindReceiptHandler takes precedence over ProcessReceipt, while the datastore notes assume ProcessReceipt alone. Both are true: bound handlers win for their receipt type and filter, and ProcessReceipt only sees receipts nothing else matched ([MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService)). The single rule:
- **One `Receipts` server module is the only code that touches either API.**
- It binds `DeveloperProduct` with a product-ID filter, plus `RobuxTransferSender` and `RobuxTransferReceiver`.
- It installs exactly one ProcessReceipt fallback for anything unmatched (rewarded ads, legacy). That fallback returns NotProcessedYet for unknown IDs.
- Every path calls one pure core: `(receipt, profile) -> (decision, newProfile)`. The core dedupes on `PurchaseId` or `TransferRequestId` stored inside the same session-locked ProfileStore profile.
- The core returns Processed (or PurchaseGranted on the fallback) **only after the save is confirmed**.
- The core is unit-tested in Lune. The engine wiring gets one Jest smoke test.
- Before using any `Enum.ReceiptType` member, the skill should tell agents to check that it exists in the current engine.

**Jest scope: `roblox/*` only.** The brief named `jsdotlua/jest-lua`, but that scope stopped at 3.10.0 in December 2024 and cannot run on Lune anyway ([jest-lua](https://github.com/jsdotlua/jest-lua)). Roblox now publishes `roblox/jest`, `roblox/jest-globals` (3.21.0), `roblox/react`, `roblox/react-roblox` (17.3.14) and `roblox/react-test-renderer` on Wally ([wally-index](https://github.com/UpliftGames/wally-index/blob/main/roblox/jest)).
- **Use the `roblox/*` scope for all of them, pinned exactly.**
- **Never mix in `jsdotlua/*`.** Two copies of shared internals break React hooks and Jest globals.
- This overrides the brief. The testing and ui skills should both state it, and the check script could fail if `wally.lock` contains `jsdotlua/`.

**Server Authority: a per-game human decision.** `Workspace.AuthorityMode` reached full release on 2026-07-09 ([DevForum](https://devforum.roblox.com/t/full-release-ship-fair-and-competitive-games-with-server-authority/4727993), [docs](https://create.roblox.com/docs/projects/server-authority)). Turning it on forces NextGenerationReplication, PlayerScriptsUseInputActionSystem, Deferred signals, StreamingEnabled and UseFixedSimulation. It costs more server CPU and adds lag on mobile and console, and Roblox itself says it is not the right choice for every game. Consequences per skill:
- **architecture:** gameplay state moves into functions bound with `RunService:BindToSimulation` and into attributes written only inside them. Timing uses `time()`.
- **networking:** remotes are not synchronized with the simulation timeline, so input must flow through InputActions and prediction APIs rather than remotes. The limits are 8 animation tracks, 64 attributes and 50-character attribute names.
- **ui:** the Input Action System is mandatory immediately.
- **performance:** budget the extra server CPU and test on mobile and console.

**Whatever the choice, all skills write code that assumes Deferred signals, streaming and the Input Action System**, so flipping the switch later is cheap.

**Remote registry.** architecture wants remotes declared per feature, and networking wants one central registry. The resolution:
- Each feature declares its remotes in its own module.
- One shared `Net` helper creates them all before any feature's `start` runs.
- `Net.onServer(name, validator, rateLimit, handler)` refuses to register a handler without a validator and a limiter.

**Tool pins: pending updates.** The skeleton pins differ from the notes:

| Tool | Skeleton pin | Notes recommend | Status |
|---|---|---|---|
| rojo | 7.7.0 | 7.7.1 (Windows `\\?\` path fix, 2026-10-02) | pending bump |
| selene | 0.31.0 | 0.33.0 (2026-11-30) | pending bump |
| wally | | 0.3.2 (0.4.0 is alpha) | keep |
| stylua | | 2.6.0 | |
| lune | | 0.11.2 | |
| rocale-cli | | 0.1.3 | new |
| jest-roblox (cli) | | 0.4.12 | new |

Bump both pins together and re-run `lune run check`. A selene minor bump can add lints that fail existing code. CI installs the pins with [setup-rokit](https://github.com/CompeyDev/setup-rokit).

**Headless engine runner and `lune run check`.** Keep `lune run check` as the fast, secret-free gate: selene, stylua `--check`, luau-lsp analyze, rojo build, and the Lune specs. This mirrors the Halo & Horns CI order ([workflow](https://github.com/sploithunter/HaloAndHorns/blob/2bb20c925ef15faa3de9cfcfb6f879ca8ddcc976/.github/workflows/ci.yml)). Add a separate engine step:
- **Locally:** `jest-roblox --backend studio-cli`. It runs a hidden, isolated Studio and needs Studio logged in and rojo on PATH. Exit codes: 0 pass, 1 fail, 2 config, 3 infra. `--formatters agent` gives compact output for agents ([backends](https://github.com/christopher-buss/jest-roblox-cli/blob/main/skills/jest-roblox-cli/references/backends.md)).
- **In CI:** `--backend open-cloud` with `ROBLOX_OPEN_CLOUD_API_KEY`, `ROBLOX_UNIVERSE_ID` and `ROBLOX_PLACE_ID`, or `rocale-cli run` as the Roblox-maintained fallback ([rocale-cli](https://github.com/Roblox/rocale-cli), [Roblox OCALE workflow](https://github.com/Roblox/jest-roblox/blob/master/.github/workflows/ocale.yml)).
- **Open Cloud Luau Execution constraints** ([docs](https://create.roblox.com/docs/cloud/reference/features/luau-execution.md)):
  - Scopes: `universe.place.luau-execution-session:write` plus `universe-places:write`.
  - At most 5 task creates per minute, 5 minutes per task, and 10 incomplete tasks per place.
  - No physics simulation, and scripts do not auto-run.
  - **DataStores are real.**
  - Uploads land as a Saved version of the place ([ocaleSdk](https://github.com/Roblox/rocale-cli/blob/main/src/core/ocaleSdk.luau)).
- So the CI target must be a **private test universe**. The CI job should run only on same-repo `pull_request` events (never `pull_request_target`), use a concurrency group, set a 10-minute timeout, and retry on 429 itself, because jest-roblox-cli does not.

The local `check.ps1` order becomes: `wally install`, selene, stylua, rojo build, `lune run test`, `jest-roblox --backend studio-cli`.

## Decisions the human must make

1. **Server Authority** on or off for each game, accepting the CPU and mobile costs above.
2. **UI framework:** React Luau on `roblox/*` (recommended) or Vide.
3. **Persistence library:** ProfileStore (recommended, stale since July 2025) or Lapis.
4. **Networking:** plain remotes with the Net helper (recommended) or Blink/Zap code generation for bandwidth-heavy games.
5. **Create the private test universe, a user-owned Open Cloud key with the scopes above, and CI secrets** for engine tests.
6. **Approve the pin bumps:** rojo 7.7.0 to 7.7.1 and selene 0.31.0 to 0.33.0.
7. **Audience target and creator verification** (16+ vs all ages, ID/2FA/Plus or fee).
8. **Content questionnaire answers**, and re-submission whenever features change them.
9. **Product creation and pricing.** Agents only reference IDs from the config module.
10. **Turn off Studio API access on the production universe.**
11. **Kill-switch config source** for risky content, since the "Configs" product is unverified.
12. **Opt in to `PlayerScriptsUseInputActionSystem` early**, before it becomes default-on in early 2027, and check any PlayerModule forks.

## Conclusion

The new skills are mostly rule sets that stop known 2026 traps. The two most important are a single owner for every receipt with a Lune-tested pure core, and a strict split between the secret-free `lune run check` gate and an engine tier that runs against a private universe, because Open Cloud Luau Execution writes to real DataStores. The biggest change from the brief is the move to the `roblox/*` package scope for Jest and React. Mixing scopes breaks hooks and globals, so it should be both a written rule and a lockfile check.

Several facts here may change soon:
- jest-roblox-cli has one maintainer.
- ProfileStore has had no commits for 17 months.
- `.config` aliases are three days old.
- The late-2026 physics and rendering changes are announced but unconfirmed.

The skills should give agents a rule ("read the live doc", "check the enum exists", "pin exactly") rather than freeze numbers that the platform keeps changing. The publishing thresholds already contradict each other across sources.
