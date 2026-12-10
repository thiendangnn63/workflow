# Roblox Monetization (state as of December 2026)

Scope: notes to be distilled into a `roblox-monetization` agent skill. Agents write the purchase code; the human creates products and sets prices. Pure Luau (Rojo/Wally/Selene/StyLua/Lune/Jest-Lua). Facts only, not financial advice.

Context on the existing skill (`C:/Users/PC/.claude/skills/roblox-development/SKILL.md` and its `references/`): the only monetization content is one line in `references/programming.md:16` ("Use a per-entity sequence or operation ID when it prevents a grant or purchase from applying twice"). The skill covers nothing on MarketplaceService, receipts, passes, subscriptions, PolicyService, regional pricing, Robux transfers, ads, analytics, or purchase testing. Nothing in it is wrong about monetization; it just leaves the whole area out. A new skill must also tell agents that several APIs and programs changed in 2025–2026 (listed below), because model training data will often be out of date.

## 1. Product types: what each is for, and availability in 2025–2026

### Takeaway
Developer Products (consumables, repeatable purchases) and Passes (one-time permanent perks) are still the core. 2025–2026 brought big changes. Regional/"Managed" pricing arrived. Cross-game sales of passes and dev products were disabled in May 2026 and replaced by a Robux Transfers API. Roblox Plus replaced Premium for new subscribers on 30 Apr 2026. Creator Rewards replaced Premium Payouts / Engagement-Based Payouts on 24 Jul 2025. Pass free trials started 2 Dec 2026. A new `BindReceiptHandler` receipt API was added.

### Cited Findings
**Developer Products**
- Used for items that can be bought more than once. Price range is 1 to 1 billion Robux. `receiptInfo` "contains the exact Robux amount the user paid for the product", even during price-optimization tests — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products)
- `GetDeveloperProductsAsync` returns a Pages object for building store UIs. `RankProductsAsync` (personalized ordering) has a strict rate limit, so call it once at join. `RecommendTopProductsAsync` returns up to 50 "Top Picks" and needs at least one purchase in the last 28 days — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products)
- "Listed" dev products and passes appear outside the game (store tab, home, search, post-purchase page). Roblox checks ProcessReceipt "on an ongoing basis". If it detects a problem, the product stops showing outside the game until it is fixed. A flagged product loses only external eligibility; in-game sales are unaffected — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products); [DevForum tutorial on the "ProcessReceipt needs a fix" banner, 3 Oct 2026 (author sells a related module, partly promotional)](https://devforum.roblox.com/t/fix-the-processreceipt-needs-a-fix-banner-and-sell-your-products-outside-your-game/4910527)

**Passes (formerly "Game Passes")**
- Used for one-time purchases granting a permanent privilege. Creator Hub > Monetization > Passes. Icon must be 512x512 or smaller, .jpg/.png/.bmp, and important details must stay inside the circle. Promoted on-sale passes must be priced above 49 and below 801 Robux — [Passes](https://create.roblox.com/docs/production/monetization/game-passes)
- **Free trials (new):** "December 2, 2026: free trials become available for any pass that has them enabled." New passes have trials disabled by default. Each player gets one trial per pass, lasting one session, and only one trial can be active at a time. During a trial, `UserOwnsGamePassAsync` returns true and `PromptGamePassPurchaseFinished` fires with `purchaseSuccess = true` — [Passes](https://create.roblox.com/docs/production/monetization/game-passes)

**Cross-game sales disabled → Robux Transfers API (2026)**
- Announced 4 May 2026, effective 29 May. Roblox is "discontinuing the ability to sell developer products and passes outside of the originating game or experience details page (EDP)". Affiliate sales also end. EDP sales and cross-game avatar item sales are not affected. Staff: "no plans, at this time, to allow exceptions", even for games with the same owner or group — [DevForum announcement](https://devforum.roblox.com/t/disabling-cross-game-sales-of-passes-and-dev-products-and-introducing-the-transfers-api/4618396). The dev-products and passes docs say "Starting May 30, 2026". **Date conflict: 29 vs 30 May.** Either way it is in effect now — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products)
- Transfers: `MarketplaceService:PromptRobuxTransferAsync(sender, receiverUserId, amount): string` (yields) returns a `TransferRequestId`. Call it from the server. The amount must be 10–500 Robux per transaction. The game earns 10% and the recipient 90%. Roblox takes no fee. The game's 10% is DevEx-eligible; the recipient's share is not — [Robux transfers](https://create.roblox.com/docs/production/monetization/robux-transfers); [announcement](https://devforum.roblox.com/t/disabling-cross-game-sales-of-passes-and-dev-products-and-introducing-the-transfers-api/4618396)
- Senders need Roblox Plus; receivers do not. Starting limits are 500 Robux/day and 1,000/month. Users 18+ must be age-checked. Under-18 users need a linked parent and parental approval per transfer. If the recipient doesn't finish safety steps within 7 days, the transfer is reversed. The API "cannot be used to pay others" (use group payouts for collaborators) — [announcement](https://devforum.roblox.com/t/disabling-cross-game-sales-of-passes-and-dev-products-and-introducing-the-transfers-api/4618396)
- Receipts arrive through `BindReceiptHandler(Enum.ReceiptType.RobuxTransferSender | RobuxTransferReceiver, handler)`, which returns `Enum.ReceiptDecision.Processed` or `NotProcessedYet`. Dedupe on `TransferRequestId` with `UpdateAsync` — [Robux transfers](https://create.roblox.com/docs/production/monetization/robux-transfers); [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService)

**Subscriptions (experience subscriptions)**
- Recurring monthly benefits that last only while the user keeps paying ("auto-renewing, not one-time purchases"). Tiers that exclude each other (Bronze/Silver/Gold) aren't supported, and a user can hold all of a game's subscriptions at once — [Subscriptions](https://create.roblox.com/docs/production/monetization/subscriptions)
- Robux-priced subscriptions: open to all creators, minimum 49 Robux, Regional Pricing always on. Creator share is 70% each month with a ~5-day hold. Local-currency subscriptions: only $2.99/$4.99/$7.99/$9.99/$14.99, Web/App Store/Google Play only, not in China, India, Japan, Vietnam and others. Creator needs ID or phone verification. Creator gets 70% in month 1 and 100% after, with a 30-day hold, paid in Robux — [Subscriptions](https://create.roblox.com/docs/production/monetization/subscriptions)
- Code: `GetUserSubscriptionStatusAsync(player, subscriptionId)` is server-only. React to `Players.UserSubscriptionStatusChanged` and check on `PlayerAdded`. `PromptSubscriptionPurchase` can be called from the client. The docs sample waits about 10 s after `PromptSubscriptionPurchaseFinished` before re-checking, because registration lags. Rules: show price and duration in game; benefits must be identical on every platform; honor them for the full term; no off-platform purchase steering; no extra tasks after payment (battle passes excepted). Robux subscriptions are not refundable — [Subscriptions](https://create.roblox.com/docs/production/monetization/subscriptions)
- Players can be checked with `PolicyService` `IsEligibleToPurchaseSubscription` — [PolicyService](https://create.roblox.com/docs/reference/engine/classes/PolicyService.md)

**Premium → Roblox Plus (2026); Premium Payouts → Creator Rewards (2025)**
- "Effective July 24, 2025, the Engagement-Based Payouts program is deprecated and has been replaced by the Creator Rewards program." — [Premium payouts](https://create.roblox.com/docs/production/monetization/premium-payouts)
- Creator Rewards (live 24 Jul 2025) also replaces the Creator Affiliate program. Enrollment is automatic. The Daily Engagement Reward pays 5 Robux when an "Active Spender" (spent at least $9.99 in the last 60 days) plays 10+ minutes in a day and the game is among the first three that user launched that day. The Audience Expansion Reward is a 35% share on the first $100 of Robux purchases by new or returning users; it requires Tipalti registration and average DAU of 100. Rewards have a 60-day hold — [DevForum Creator Rewards](https://devforum.roblox.com/t/introducing-creator-rewards-earn-more-by-growing-the-community/3777628)
- Roblox Plus: announced 10 Apr 2026, launched 30 Apr 2026 at $4.99/month. Premium is no longer sold to new subscribers; changes to existing Premium took effect 30 May 2026 (10% Robux purchase bonus and Premium logo removed). Plus subscribers get 10% off Robux purchases, rising to 20% from the third consecutive month, funded by Roblox. **"Don't hard-code prices. Use GetProductInfoAsync"** to show the discounted price — [DevForum Introducing Roblox Plus](https://devforum.roblox.com/t/introducing-roblox-plus/4567894)
- Creators can prompt Plus sign-up in game with `PromptRobloxSubscriptionPurchase`. They earn 250 Robux/month for each new subscriber's first three consecutive months ("up to 750 Robux per newly acquired Plus subscriber"). Plus subscribers get free paid-private-server access. Creators are paid when a subscriber spends 60+ cumulative minutes in 30 days in their paid private servers (top 5 servers per subscriber, cap 100 Robux per subscriber per server) — [Introducing Roblox Plus](https://devforum.roblox.com/t/introducing-roblox-plus/4567894)
- `PromptPremiumPurchase` is marked deprecated in the API reference. The Premium payouts guide still documents it, along with `Enum.MembershipType.Premium` checks — [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService); [Premium payouts](https://create.roblox.com/docs/production/monetization/premium-payouts)

**Avatar items, commerce/physical goods, ads**
- Avatar items: regional pricing rollout began 9 Jun 2025, set in the Pricing section of Publish to Marketplace — [Regional Pricing for Avatar Items](https://devforum.roblox.com/t/regional-pricing-for-avatar-items/3676358); [Regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing). Cross-game avatar item sales still work after May 2026 — [announcement](https://devforum.roblox.com/t/disabling-cross-game-sales-of-passes-and-dev-products-and-introducing-the-transfers-api/4618396)
- Commerce APIs (May 2025): sell physical goods inside experiences, with Shopify as the first partner, bundled with digital items — [Roblox newsroom](https://about.roblox.com/newsroom/2025/05/roblox-launches-shopify-integration-amp-licensing-program). Creator eligibility per DevForum: 18+, ID and email verified with 2FA, Shopify merchant, good standing — [DevForum](https://devforum.roblox.com/t/expanding-how-commerce-can-help-you-earn-and-grow-your-communities/3651181). The docs say requirements may change and a later version adds "submitted Business Information" (**sources conflict**) — [Commerce products](https://create.roblox.com/docs/production/monetization/commerce-products). Gate buyers with `PolicyService` `IsEligibleToPurchaseCommerceProduct` — [PolicyService](https://create.roblox.com/docs/reference/engine/classes/PolicyService)
- Rewarded video ads: open to all ads-eligible creators since Feb 2026 — [DevForum](https://devforum.roblox.com/t/rewarded-video-ads-are-now-available-to-all-ads-eligible-creators/4063278). Publisher must be 13+, ID-verified, use 2FA, run a public game with an approved questionnaire and about 2,000+ unique visitors/month. On the client, check `AdService:GetAdAvailabilityNowAsync(Enum.AdFormat.RewardedVideo)`. On the server, call `AdService:CreateAdRewardFromDevProductId(id)` then `ShowRewardedVideoAdAsync(player, reward)`. **The reward is delivered through `ProcessReceipt`.** The reward must be a dev product normally sold in game; not randomized; granted immediately; ads can't be forced as a progress gate — [Rewarded video ads](https://create.roblox.com/docs/production/promotion/rewarded-video-ads)
- `PolicyService` `AreAdsAllowed` covers immersive ads — [PolicyService](https://create.roblox.com/docs/reference/engine/classes/PolicyService.md)

### Inferences
- Agents must treat "Premium" code paths as legacy. New "member perk" logic should consider Plus / `GetRobloxSubscriptionDetailsAsync`, but the exact Plus detection API is unverified (see Gaps).
- Donation or "tip jar" games that relied on players' own passes or dev products must use the Transfers API. Agents should never build cross-game pass selling.
- Since rewarded-ad rewards arrive as dev-product receipts, the receipt router must have a handler for the ad-reward product ID. Otherwise ad viewers get nothing, or the receipt is left unresolved.

### Gaps
- No primary source found on how to detect Plus membership in Luau (whether `MembershipType` has a Plus value, or what `GetRobloxSubscriptionDetailsAsync` returns).
- The ReceiptType enum page says BindReceiptHandler covers dev products, but I found no dedicated DevForum announcement for that.
- Commerce eligibility is unsettled (sources conflict).

## 2. ProcessReceipt / BindReceiptHandler done right

### Takeaway
There is exactly one `ProcessReceipt` per place, or per-product `BindReceiptHandler(Enum.ReceiptType.DeveloperProduct, ...)` handlers that take precedence and fall back to `ProcessReceipt`. Claim the `PurchaseId` atomically in the player's persisted data before or together with the grant. Return `PurchaseGranted` only after that write is durably saved. Return `NotProcessedYet` when the player or data isn't ready or the grant failed. Never grant from `PromptProductPurchaseFinished`.

### Cited Findings
- "This can only be done once by one server-side script." Handlers mapped by product ID must "return true for the transaction to be successful." "The firing of PromptProductPurchaseFinished does not mean that a user has successfully purchased an item." — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products)
- **Official sample bug:** it checks only the `pcall` success flag, not the handler's return value, so a handler that returns nothing still returns `PurchaseGranted` — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products); same criticism in the [DevForum banner tutorial](https://devforum.roblox.com/t/fix-the-processreceipt-needs-a-fix-banner-and-sell-your-products-outside-your-game/4910527)
- Roblox doesn't keep a per-user dev product purchase history ("Roblox itself does not record the purchase history of developer products by specific users"), so the game must keep its own records — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products)
- The API reference sample records each `PurchaseId` with DataStore `UpdateAsync`. Grant handlers "must never yield since they're called later within an UpdateAsync() callback". The sample "does not completely mitigate cross-server data failure scenarios" — [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService)
- **BindReceiptHandler (new 2026):** `MarketplaceService:BindReceiptHandler(transactionType: Enum.ReceiptType, handler, filter: {any}?): RBXScriptConnection`. A filter array binds the handler to specific product IDs; omit it for a catch-all. It returns `Enum.ReceiptDecision` (`Processed`/`NotProcessedYet`), not `ProductPurchaseDecision` — [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService). `ReceiptType.DeveloperProduct` receipts include ProductId, CurrencyType, CurrencySpent. A bound handler replaces the legacy `ProcessReceipt`, which then handles only receipts with no matching bound handler — [ReceiptType enum](https://create.roblox.com/docs/en-us/reference/engine/enums/ReceiptType.md)
- Retry behavior: the docs sample says `NotProcessedYet` "tries again next time the user joins the game" — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products). The banner tutorial quotes the docs saying retries happen only on another dev product purchase or a rejoin, and quotes a Roblox staffer saying receipts are polled every 10 s. A handler still running at the next poll can cause "already being processed" errors, so keep waits under 10 s. The docs reportedly say the callback "can yield for as long as the server is running" — [DevForum banner tutorial](https://devforum.roblox.com/t/fix-the-processreceipt-needs-a-fix-banner-and-sell-your-products-outside-your-game/4910527) (secondary; not verified on a primary page)
- With external (Listed) sales, the buyer joins later, the callback runs on join, and their data may not be loaded yet. The same purchase can run on two servers at once — [DevForum banner tutorial](https://devforum.roblox.com/t/fix-the-processreceipt-needs-a-fix-banner-and-sell-your-products-outside-your-game/4910527)
- **ProfileStore pattern (official ProfileStore docs):** keep `profile.Data.PurchaseIdCache` capped at `PURCHASE_ID_CACHE_SIZE = 100`, removing the oldest first. Wait while `profile == nil and player.Parent == Players`. If the PurchaseId is new, grant (inside `pcall`, no `Save` in the product function) and append the id. Then call `profile:Save()` and wait on `OnAfterSave` until the id appears in `profile.LastSavedData.PurchaseIdCache`, and only then return `PurchaseGranted`. If `profile:IsActive()` becomes false or the grant errors, return `NotProcessedYet` — [ProfileStore Developer Products](https://madstudioroblox.github.io/ProfileStore/devproducts/)

### Reference implementation outline (Luau, server only, ProfileStore)
```lua
-- ServerScriptService/Monetization/Receipts.server.luau  (the ONLY receipt owner in the place)
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local Profiles = require(...) -- project's ProfileStore wrapper: get(player) -> profile?

local CACHE_SIZE = 100
local WAIT_FOR_PROFILE = 8 -- seconds; stay under the ~10 s poll interval

-- productId -> grant(profile, player, receipt) : boolean   (no yields, mutate profile.Data only)
local GRANTS: {[number]: (any, Player, any) -> boolean} = require(script.Parent.ProductGrants)

local function waitProfile(player)
    local t = os.clock()
    local p = Profiles.get(player)
    while not p and player.Parent == Players and os.clock() - t < WAIT_FOR_PROFILE do
        task.wait(0.25); p = Profiles.get(player)
    end
    return p
end

local function process(receipt)
    local player = Players:GetPlayerByUserId(receipt.PlayerId)
    if not player then return false end                    -- retried on rejoin
    local grant = GRANTS[receipt.ProductId]
    if not grant then warn("no handler", receipt.ProductId) return false end
    local profile = waitProfile(player)
    if not profile or not profile:IsActive() then return false end
    local cache = profile.Data.PurchaseIdCache
    if not table.find(cache, receipt.PurchaseId) then
        local ok, granted = pcall(grant, profile, player, receipt)
        if not ok or granted ~= true then return false end  -- check the RETURN VALUE, not just pcall
        table.insert(cache, receipt.PurchaseId)
        while #cache > CACHE_SIZE do table.remove(cache, 1) end
    end
    -- wait until the id is durably saved (ProfileStore: Save + OnAfterSave / LastSavedData)
    return Profiles.awaitSaved(profile, receipt.PurchaseId)  -- false if session ended
end

MarketplaceService.ProcessReceipt = function(receipt)
    return if process(receipt) then Enum.ProductPurchaseDecision.PurchaseGranted
        else Enum.ProductPurchaseDecision.NotProcessedYet
end
-- Variant: MarketplaceService:BindReceiptHandler(Enum.ReceiptType.DeveloperProduct, fn, {ids})
-- returning Enum.ReceiptDecision.Processed / NotProcessedYet.
```
Test the `process` function with Jest-Lua by mocking `Players`, `Profiles` and `GRANTS`. Cover: the same PurchaseId twice gives one grant; a handler returning nil gives NotProcessedYet; a missing player gives NotProcessedYet; an unknown product gives NotProcessedYet.

### Inferences
- With session locking, a second server can't hold the profile, so the PurchaseId cache in profile data is atomic per session. Duplicate delivery to two servers is safe because only the server holding the profile can grant; the other waits, times out, and returns `NotProcessedYet`.
- Without ProfileStore, use `DataStore:UpdateAsync` keyed per player with the PurchaseId list inside the same document as the granted currency. A separate "purchase log" store can't commit atomically together with the grant.
- Ad-reward receipts (rewarded video) and possibly Plus-related flows also come through here. Every listed or ad-reward product needs a handler.

### Gaps
- No primary-source statement on the exact retry schedule (on rejoin vs. a 10 s poll vs. on the next purchase), or on whether receipts expire.
- I didn't confirm whether `BindReceiptHandler` and `ProcessReceipt` can be set by different scripts, beyond the enum doc's fallback statement.

## 3. Passes: ownership checks, purchase-finished event, granting

### Takeaway
The pass guidance changed with free trials (Dec 2026). Call `UserOwnsGamePassAsync` whenever access matters (Roblox caches it internally). Don't persist ownership. Use `GetPassOwnershipAsync(...).Owned` before granting anything permanent, because trials make `UserOwnsGamePassAsync` and `PromptGamePassPurchaseFinished` report true.

### Cited Findings
- "Call UserOwnsGamePassAsync every time access matters", on join, on spawn, and when the benefit is used. Don't store ownership in saved data or session tables; Roblox caches results internally so repeat calls are cheap. On failure, deny access and retry at the next check — [Passes](https://create.roblox.com/docs/production/monetization/game-passes)
- `PromptGamePassPurchaseFinished(player, passId, purchaseSuccess)`: check the id and `purchaseSuccess`. It also fires when a free trial starts, so "confirm the purchase with GetPassOwnershipAsync" before permanent rewards. Use its `Owned` field, not `Active` (which is true during a trial). Handle it in ServerScriptService — [Passes](https://create.roblox.com/docs/production/monetization/game-passes)
- Don't save pass benefits (inventory, currency) into data. If a pass would grant consumable currency, sell that as a dev product instead — [Passes](https://create.roblox.com/docs/production/monetization/game-passes)
- Use `GetProductInfoAsync` with `Enum.InfoType.GamePass` (the older `GetProductInfo` is deprecated) — [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService)
- **Source conflict:** the Passes guide documents `GetPassOwnershipAsync`, but my fetch of the MarketplaceService API page didn't list it (the page may have been truncated) — [Passes](https://create.roblox.com/docs/production/monetization/game-passes) vs [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService)

### Inferences
- Pattern: `applyPerks(player)` runs on `PlayerAdded`, on `CharacterAdded`, and after `PromptGamePassPurchaseFinished(success=true)`. It derives perks from a live ownership check and never writes them to the profile. Older community advice ("cache ownership in a table at join") is now outdated because trials end.

### Gaps
- No documented rate limit for `UserOwnsGamePassAsync`.

## 4. Pricing tools, price points, DevEx rate

### Takeaway
Managed (regional) pricing: always on for subscriptions, on by default for passes, opt-in for dev products (which requires dynamic price display and `GetUsersPriceLevelsAsync` gating for gifting and trading), and opt-in for avatar items. Combined with Plus discounts and price optimization, hard-coded prices in UI are now a bug. DevEx is $0.0038/Robux since 5 Sep 2025, with a 42% higher rate for qualifying adult (18+ US) spend from 8 Jun 2026.

### Cited Findings
- Managed Pricing: you set a default price and Roblox adjusts it by region. Regional prices never go more than 70% below the default and never above it. Economic location uses VPN usage, billing and account history; if it can't be determined, the user sees the default — [Regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing)
- Passes: enabled by default (Disable Managed Pricing per pass). Dev products: opt-in, after confirming "dynamically scripted prices" and implementing `GetUsersPriceLevelsAsync`. Subscriptions (Robux): always on. Avatar items: set in Publish to Marketplace pricing — [Regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing)
- Hard-coded prices mean "users are charged the correct region-specific price but the UI still shows them the hard-coded value." There is a dynamic price check tool (up to 5 test accounts, "Price pinned" or "Location pinned"). Display prices with `GetProductInfoAsync` / `GetDeveloperProductsAsync` — [Regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing)
- `GetUsersPriceLevelsAsync` returns 1–1000 (1000 = full price). Use it to stop gift or trade arbitrage, e.g. allow gifts only if sender level ≥ recipient level, and trades only between equal levels. Don't cache results past the session; call it at join — [Regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing)
- Timeline: passes regional pricing opened to all on 24 Apr 2025 — [DevForum passes](https://devforum.roblox.com/t/introducing-regional-pricing-for-passes/3621382); [Roblox newsroom Apr 2025](https://about.roblox.com/newsroom/2025/04/roblox-launches-regional-pricing-for-in-experience-items). Avatar items 9 Jun 2025, with Roblox citing +26% paying users for passes — [DevForum avatar items](https://devforum.roblox.com/t/regional-pricing-for-avatar-items/3676358). Dev products announcement (date not confirmed) — [DevForum dev products](https://devforum.roblox.com/t/introducing-regional-pricing-for-developer-products/3971235)
- Price optimization shows personalized prices, so the price-display script must run on the client — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products)
- DevEx: raised 8.5% to $0.0038/Robux (100,000 Robux ≈ $380), effective 5 Sep 2025 — [BusinessWire Sep 2025](https://www.businesswire.com/news/home/20250905587466/en); [PocketGamer.biz](https://www.pocketgamer.biz/roblox-creators-will-now-earn-85-more-from-developer-exchange). From 8 Jun 2026, a 42% higher rate (≈$0.005396/Robux per Tubefilter) applies to spend by US players 18+ in eligible games ("novel", R15) — [Roblox newsroom Apr 2026](https://about.roblox.com/newsroom/2026/04/roblox-fuels-high-fidelity-games-over-18-players-increases-qualifying-devex-rate-42); [Tubefilter](https://www.tubefilter.com/2026/05/01/roblox-hikes-developer-earnings-by-42-but-only-if-they-make-games-aimed-at-adults/)

### Inferences
- Skill rule: UI price labels must always come from `GetProductInfoAsync` / `GetDeveloperProductsAsync` (client side for personalized prices). Never put literal Robux amounts in UI code. Any gifting or trading feature must gate on price levels before the human enables Managed Pricing for dev products.
- Server-side economy math (e.g. "value per Robux") must use `receipt.CurrencySpent`, never a constant price.

### Gaps
- I found no authoritative source on "typical price points"; leave pricing to the human. No confirmation that the 8 Jun 2026 rate went live as announced.

## 5. Policy and compliance

### Takeaway
Paid random items (directly or indirectly bought with Robux) need exact percentage odds shown before purchase and a per-player `PolicyService` gate. In the UK and Brazil, games that declare paid random items but don't use the API become unavailable to under-18 users. Use `GetPolicyInfoForPlayerAsync` for ads, trading, subscriptions, commerce and content sharing too. Refund rules are product-specific.

### Cited Findings
- Paid random items cover capsules (wheels, eggs, chests), enhancement or combination items, and probability modifiers (luck boosts, pity). This applies to Robux and to in-game currency bought with Robux, including keys, re-roll tokens and tickets. Show all outcomes with numerical percentage odds that sum to exactly 100% before purchase; a lone (i) icon is not enough; odds must update for once-only outcomes and while boosts are active. Randomized rewards earned without Robux or paid currency don't need disclosure — [Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items)
- When `ArePaidRandomItemsRestricted` is true, pick one: a free earnable path, a fixed disclosed order, direct sale of specific outcomes priced at expected value, remove or hide, block with an error, or move the user away. When `IsPaidItemTradingAllowed` is false, ineligible users must not trade paid or random outcomes — [Paid random items](https://create.roblox.com/docs/production/monetization/paid-random-items)
- UK: games without the API become unavailable to UK users under 18 — [DevForum UK update](https://devforum.roblox.com/t/update-on-paid-random-items-restriction-for-uk-users-under-18/3072183). Brazil (ECA Digital): users under 18 are ineligible for paid random items, 18+ need an age check, and games that declare paid random items but don't use PolicyService are unplayable for Brazilian under-18s — [Roblox Help, Brazil Digital ECA](https://en.help.roblox.com/hc/cs/articles/48706630819476-Brazil-Digital-ECA-Updates) (from a search snippet; the page returned 403 to my fetch)
- `GetPolicyInfoForPlayerAsync` keys: `AreAdsAllowed`, `ArePaidRandomItemsRestricted`, `IsContentSharingAllowed`, `IsEligibleToPurchaseCommerceProduct`, `IsEligibleToPurchaseSubscription`, `IsPaidItemTradingAllowed`, `IsPhotoToAvatarAllowed`, `IsSubjectToChinaPolicies`, `IsEndlessContentLoadAllowed`, `IsEndlessContentAutoplayAllowed`. `AllowedExternalLinkReferences` is legacy and always empty. The call yields, so wrap it in `pcall`. A client can query only the local player. It errors after more than 100 pending calls — [PolicyService.md](https://create.roblox.com/docs/reference/engine/classes/PolicyService.md)
- Community point (not official): hiding UI isn't enforcement, because exploiters can call `PromptProductPurchase` directly. Check eligibility on the server — [DevForum thread, Aug 2026](https://devforum.roblox.com/t/handling-paid-random-items-for-users-with-policy-restrictions/4807642)
- Unlisted products never appear outside the game — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products). Keep random-item and limited (time, quantity, place, role) products Unlisted — [DevForum banner tutorial](https://devforum.roblox.com/t/fix-the-processreceipt-needs-a-fix-banner-and-sell-your-products-outside-your-game/4910527) (secondary)
- Premium guidance (legacy, still a sound norm): Premium "should not be a 'requirement' to enjoy a game"; offer cosmetic perks, not advantages others can't match; don't promise Robux or out-of-game rewards — [Premium payouts](https://create.roblox.com/docs/production/monetization/premium-payouts)
- Under-13 restrictions on unrated experiences and gambling-like content were reported — [TechCrunch](https://techcrunch.com/?p=2912012) (enforcement year not confirmed)
- Ads: rewarded video publishers need an approved maturity questionnaire, and rewards can't be randomized — [Rewarded video ads](https://create.roblox.com/docs/production/promotion/rewarded-video-ads)
- Refunds: Robux subscriptions are not refundable; local-currency refunds inside the hold cancel the payout, and later ones are deducted from the creator's balance — [Subscriptions](https://create.roblox.com/docs/production/monetization/subscriptions). Creators' 10% share of Robux transfers is held and can be rolled back (e.g. if the game is moderated) — [announcement](https://devforum.roblox.com/t/disabling-cross-game-sales-of-passes-and-dev-products-and-introducing-the-transfers-api/4618396)

### Inferences
- The server must gate paid-random purchases twice: before prompting (UX), and inside the receipt handler. If a restricted player's receipt still arrives, the handler should grant a non-random equivalent or the disclosed fixed outcome. It must not refuse to process forever, because that leaves the receipt unresolved.
- Cache policy info per player for the session (call at join with pcall; on failure default to the restrictive value). This is an inference; the docs say nothing about caching.

### Gaps
- No primary-source text found on a general Roblox "pay-to-win" rule. The norms above come from Premium and subscription guidance only.
- I didn't find an authoritative description of how the maturity/content questionnaire's "paid random items" and other monetization declarations change discovery or availability, beyond the UK and Brazil cases.
- Refund policy for dev products and passes wasn't found.

## 6. Analytics for monetization

### Takeaway
Log every Robux-driven grant and currency sink with `AnalyticsService:LogEconomyEvent` from the server, in published games, with an itemSKU. Use `IAP` as the transaction type for Robux purchases.

### Cited Findings
- Signature (from the examples): `LogEconomyEvent(player, Enum.AnalyticsEconomyFlowType.Source|Sink, currencyName, amount, endingBalance, transactionType, itemSKU?)`. `amount` is always positive. Transaction types: IAP, TimedReward, Onboarding, Shop, Gameplay, ContextualPurchase, or custom. Without an itemSKU the dashboard shows N/A. Up to 5 currencies. "Events can't be sent from the client or Studio." Custom fields are documented separately — [Economy events](https://create.roblox.com/docs/production/analytics/economy-events)
- Dev product analytics are on the Analytics tab, and sales data can be downloaded — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products). Free-trial revenue and conversion are on the Free Trials page — [Passes](https://create.roblox.com/docs/production/monetization/game-passes). Plus earnings: Creations > game > Monetization > Roblox Plus — [Introducing Roblox Plus](https://devforum.roblox.com/t/introducing-roblox-plus/4567894). Ads: `RegisterAdOpportunityAsync` tracks ad offers — [Rewarded video ads](https://create.roblox.com/docs/production/promotion/rewarded-video-ads)

### Inferences
- Log the IAP source event inside the receipt grant, only on the first grant of a PurchaseId, so retries don't double-count.

### Gaps
- Funnel events (`LogFunnelStepEvent` / `LogOnboardingFunnelStepEvent`, purchase funnels) and rate limits weren't covered by the pages fetched.

## 7. Testing purchases

### Takeaway
Studio Play solo simulates purchases (a "test purchase", no charge) and invokes ProcessReceipt. Team Test reportedly doesn't fire ProcessReceipt. The receipt logic should be a pure function tested with Jest-Lua mocks. External-sales "test mode" in Creator Hub costs real Robux and is a human-only step.

### Cited Findings
- In Studio, the prompt reads "This is a test purchase; your account will not be charged", and the engine calls ProcessReceipt — DevForum reports from search snippets, e.g. [Mock purchases in Studio](https://devforum.roblox.com/t/mock-purchases-in-studio/26974), [Dev Product works within Studio but not Team Test](https://devforum.roblox.com/t/dev-product-works-within-studio-but-not-in-game-or-team-test/1377591) (no official page confirmed)
- In Team Test or Team Create, the purchase succeeds but ProcessReceipt is never invoked — [DevForum](https://devforum.roblox.com/t/marketplaceserviceprocessreceipt-is-not-called-in-team-test/3983692); [older report](https://devforum.roblox.com/t/processreceipt-does-not-fire-with-teamtest-in-team-create/307364)
- External purchase test mode: Monetization > Developer Products > ⋮ > External Purchase Settings > enable test mode, tick "Allow external purchases" on a cheap product, buy from the game's Store tab, join, confirm, then confirm the fix in the Shop report. **Costs real Robux** — [DevForum banner tutorial](https://devforum.roblox.com/t/fix-the-processreceipt-needs-a-fix-banner-and-sell-your-products-outside-your-game/4910527)
- `AnalyticsService` events don't send from Studio — [Economy events](https://create.roblox.com/docs/production/analytics/economy-events). Price display can be checked with the dynamic price check tool (Price/Location pinned) — [Regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing)

### Inferences
- The agent workflow: unit-test the receipt router with Lune/Jest-Lua using fake receipts (duplicate PurchaseId, absent player, nil-returning handler, data not loaded, restricted-policy player). Then play-solo in Studio to buy each product once and rejoin to check persistence. Leave real-Robux external tests to the human.

### Gaps
- No official doc found that confirms Studio test-purchase behavior, or tests rewarded ads, subscriptions, or Robux transfers in Studio.

## 8. Common mistakes and exploits

### Takeaway
Most failures come from trusting the client or prompt events, skipping idempotency, or closing receipts that granted nothing.

### Cited Findings
- Granting on `PromptProductPurchaseFinished` is wrong: it doesn't confirm purchase, and external purchases never fire it — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products); [DevForum banner tutorial](https://devforum.roblox.com/t/fix-the-processreceipt-needs-a-fix-banner-and-sell-your-products-outside-your-game/4910527)
- Multiple scripts assigning `ProcessReceipt` conflict (only one is allowed). Listed products with no handler get flagged — [Developer products](https://create.roblox.com/docs/production/monetization/developer-products); [banner tutorial](https://devforum.roblox.com/t/fix-the-processreceipt-needs-a-fix-banner-and-sell-your-products-outside-your-game/4910527)
- Returning `PurchaseGranted` when the handler didn't grant (pcall ok but the handler returned nil) is a bug in the official sample — [banner tutorial](https://devforum.roblox.com/t/fix-the-processreceipt-needs-a-fix-banner-and-sell-your-products-outside-your-game/4910527)
- Double grants across servers or after redelivery if the PurchaseId isn't recorded atomically — [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService); [ProfileStore](https://madstudioroblox.github.io/ProfileStore/devproducts/)
- Treating trial ownership as a purchase, or caching pass ownership for the session — [Passes](https://create.roblox.com/docs/production/monetization/game-passes)
- Hard-coded prices with regional, Plus or optimized pricing — [Regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing); [Introducing Roblox Plus](https://devforum.roblox.com/t/introducing-roblox-plus/4567894)
- Hiding UI as the only policy gate; the client can call prompts directly — [DevForum thread](https://devforum.roblox.com/t/handling-paid-random-items-for-users-with-policy-restrictions/4807642)
- Using deprecated APIs: `GetProductInfo`, `PlayerOwnsAsset`, `PlayerOwnsBundle`, `PromptPremiumPurchase` (use the `...Async` versions) — [MarketplaceService](https://create.roblox.com/docs/reference/engine/classes/MarketplaceService)

### Inferences
- Client-trusted purchases: never accept "I bought X" via a RemoteEvent. The client may only request a prompt. The server owns grants, prices, and `UpdateAsync` writes. Validate RemoteEvent arguments when the server prompts (as in the docs' transfer sample, which checks sender, receiverUserId and amount).
- Agents must never create products, set prices, toggle Listed or Managed Pricing, or run real-Robux tests. They output a checklist of product IDs and settings for the human, and keep product IDs in one config module.

### Gaps
- No primary statistics on exploit frequency.
