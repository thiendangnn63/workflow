# Releasing a Roblox game publicly (state as of December 2026)

Research date: 2026-12-10. Primary sources: Creator Hub docs (create.roblox.com/docs) and Roblox DevForum announcements. Terminology note: Roblox docs now say "game" where they used to say "experience" (for example `projects/update-experiences` now resolves to `projects/update-games`, and links point to `publish-games-and-places`) — [search results listing both URLs](https://create.roblox.com/docs/projects/update-games); [Discovery page links](https://create.roblox.com/docs/discovery). Expect old "experience" URLs and UI labels in older guides.

## Existing roblox-development skill: what it covers, what it lacks, what is outdated

### Takeaway
The existing skill (`C:/Users/PC/.claude/skills/roblox-development/`) is about building and testing; it has no release, publishing, rating, store-page, analytics, rollback, or discovery content, so a "roblox-release" skill does not overlap with it. Nothing in it is wrong for release purposes; two notes are worth carrying over.

### Cited Findings
- The skill's SKILL.md and three references (programming.md, studio.md, field-notes.md, 76 lines total) cover client/server boundaries, persistence, Studio testing modes, profiling, Rojo/Script Sync, and source studies; a grep for publish/maturity/thumbnail/rollback/version history/analytics/shutdown found no release coverage (local read of the skill files, 2026-12-10).
- Its warning that "Studio API access on a live experience can reach production stores" matches the docs on Studio access to API services — [Data stores: enable Studio access](https://create.roblox.com/docs/cloud-services/data-stores#enable-studio-access).
- Its advice to keep data migrations compatible with existing data pairs with the docs' advice to restart servers when player data formats change — [Release game updates](https://create.roblox.com/docs/projects/update-games.md).

### Inferences
- The release skill should cross-link to roblox-development for pre-release testing (Server & Clients, device simulator, private test experience for DataStores) rather than repeat it.
- The existing skill says "experience" throughout; the release skill should use "game" (current docs and UI) and mention the old term once so agents can match older guides.

### Gaps
- Did not audit the skill's non-release claims (Script Sync, testing APIs) against current docs; outside scope.

## Publishing flow: Studio vs Rojo-built files vs Open Cloud; places in a universe; private to public; Team Create

### Takeaway
Publishing a place (uploading a version) and releasing a game (opening it to an audience) are separate steps. Studio File > Publish creates the universe and pushes versions; Open Cloud can push versions of an existing place via `PATCH /assets/v1/assets/{placeId}`; releasing to the public is done in Studio's publish flow or Creator Dashboard after the creator passes account checks and answers the content-rating question.

### Cited Findings
- First publish from Studio: File > Publish, fill in icon, thumbnail, name, optional promotional text, genre, description, Save → the game gets a UniverseID; the start place's DataModel is stored as an .rbxl in the cloud — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).
- Place size limit: 100 MB (104,857,600 bytes) — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).
- Add a place: File > Publish As, select the game, "Add as a new place", Create. Change the start place: Creator Dashboard > Configurations > Places, open the new place in Studio, File > Publish As, select the current start place, Overwrite. Docs recommend restarting servers after changing the start place of a live game — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).
- Default access after publish: only you, users with Edit access, and group members with suitable roles (also "Edit or Playtest access") — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places); [Experience settings](https://create.roblox.com/docs/studio/experience-settings.md).
- Early testers: up to 10 similar-aged friends via File > Invite early testers; testers see a preview watermark; in-game reporting stays active — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).
- Going public: File > Publish > Continue, then answer the first content-rating question (age-restricted content). No → "Content May Vary" rating, released only to age-checked users 16+. Yes → full questionnaire, released to age-checked 16+ or age-verified 18+ depending on content — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).
- Limit: up to 5 never-before-released games per day — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).
- Audience control: Creator Dashboard > Publish settings > Manage Audience > Manage access. Playtest tab (Edit/Playtest users + early testers); Public tab has a "Friends" toggle; Audience > Advanced Settings has "Exclude from recommendations" — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).
- Publishing in Studio requires version notes; Studio can draft publish notes from version notes since the last publish, which you must approve — [Version history](https://create.roblox.com/docs/projects/version-history.md).
- Open Cloud Place Publishing: `PATCH https://apis.roblox.com/assets/v1/assets/{placeId}`; multipart form with `request={"assetId": placeId, "assetType": "Place", "published": true}` and `fileContent` (.rbxl as `application/octet-stream`, .rbxlx as `application/xml`). `published: true` needs scope `universe:publish`; `published: false` (save only) needs `universe-places:write`. Key must be created under a user account; group-owned keys cannot get publish permission. Place must already exist (place ID = asset ID). Async: returns `operations/{id}`; poll `GET /assets/v1/operations/{id}` until `done`, then read `revisionId` and `isPublished`, or `error` — [Place publishing usage guide](https://create.roblox.com/docs/cloud/guides/usage-place-publishing).
- The Open Cloud upload does not update `EditableImage`, `EditableMesh`, `PartOperation`, `SurfaceAppearance`, or `BaseWrap` instances; publish from Studio after changing these — [Place publishing usage guide](https://create.roblox.com/docs/cloud/guides/usage-place-publishing).
- Size and rate limits for the Open Cloud publish are not stated on that page — [Place publishing usage guide](https://create.roblox.com/docs/cloud/guides/usage-place-publishing).
- Team Create / collaboration: if a game includes 18+ Restricted content, Studio removes non-18+ creators from active collaboration sessions — [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity).
- Collaborators who are not the owner cannot toggle "Enable Studio Access to API Services" (403 reported, staff reply) — [DevForum bug report](https://devforum.roblox.com/t/403-error-when-attempting-to-toggle-studio-access-to-api-services-as-a-collaborator/2211543).
- For group games, the group owner must meet the publishing requirements — [New Publishing Requirements (DevForum, Apr 13 2026)](https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166).

### Inferences
- Rojo-built place files: an agent can build the .rbxl from the repo and either open it in Studio and publish (human), or upload with the Open Cloud endpoint above. The Open Cloud route cannot create the universe, cannot do the first public release, and skips the Studio-only instance types listed above, so first launch is a human Studio publish.
- An agent preparing a CI publish should default to `published: false` (save) for staging and leave `published: true` to the human, matching "human publishes, agents prepare".
- Because each publish is checked against eligibility (see next sections) and group games use the owner's status, a group-owned launch needs the owner, not just a collaborator, to have done age check/ID/2FA.
- Checklist: confirm target universe ID and start place ID; confirm all places in the universe are published at the intended version; confirm the 100 MB limit; confirm version notes written.

### Gaps
- Did not fetch Rojo docs; `rojo build -o place.rbxl` and Rojo's upload command were not verified for Dec 2026 behavior.
- Did not verify the status of the older Open Cloud endpoint (`/universes/v1/{universeId}/places/{placeId}/versions?versionType=Published`) that older scripts use; the current guide documents only the `assets/v1` PATCH. Agents should check before reusing old CI scripts.
- Team Create collaborative-editing drafts (whether uncommitted script drafts are excluded from publish) are not covered on the pages read.

## Maturity and compliance questionnaire, content labels, and 2025–2026 changes

### Takeaway
"Experience Guidelines" is now the Content Maturity / Content Ratings questionnaire, moving to IARC ratings. There are five labels (Minimal, Mild, Moderate, Content May Vary, Restricted). Games with no rating have restricted playability for everyone. Since 2026 the default audience for a newly released game is age-checked users 16+; younger audiences (Roblox Kids 5–8, Roblox Select 9–15) require extra creator verification and an evaluation.

### Cited Findings
- Labels and audiences: Minimal or Mild → eligible for Roblox Kids (5–8) and Roblox Select (9–15); Moderate → Select (9–15) and standard Roblox (16+); Content May Vary → age-checked 16+ only; Restricted → age-verified 18+ only — [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity).
- Kids needs Minimal or Mild; Select needs Minimal, Mild, or "Moderate (9+)" — [Roblox Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select).
- Questionnaire structure: two versions (18+ age-verified creators vs others; the former can compare against IARC example images/videos); four parts: App type, IARC questions, Roblox questions, Preview; takes 15 minutes to 1 hour — [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity).
- Answer for the most mature/extreme content a player can encounter; only creator-made content counts, not user avatar items — [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity).
- Only creators age-verified 18+ can answer the questions that produce Restricted; ratings may take a few days if the creator is not age-verified 18+ — [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity).
- If an update changes any answer, update and resubmit — [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity).
- Roblox-specific audience floors from the questionnaire: social hangouts 16+ (with private spaces: age-verified 18+); free-form user creation 16+; built-in media sharing tools 16+; sensitive issues as primary theme 16+ and not recommended unless players are age-verified; cross-experience captured content 13+; extended AI interactions with generative AI: age-verified 18+; unplayable gambling content 13+ — [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity).
- Restricted (18+) content: servers restart to remove everyone except age-verified 18+ players — [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity).
- Unrated: "If a game does not have content ratings, Roblox restricts the playability of the game on the platform for all players." — [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity).
- IARC transition (no start date given): Kids/Select games must review and accept pre-filled IARC ratings; new Kids/Select-eligible games answer the age-restricted question first and reviewers assign IARC ratings after requirements are met; games outside Kids/Select only answer the age-restricted question unless they have restricted content. Kids/Select games without IARC ratings by January 26, 2027 may be removed from the Kids/Select catalog in Australia — [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity).
- Inaccurate answers → private message, feedback on the Content Ratings page, and moderation action; repeated inaccuracy can affect the game and account. Appeals via the game's Issues & appeals page, roblox.com/report-appeals, or Support (Content Maturity subcategory) — [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity).
- Timeline: April 13, 2026 announcement of tiered publishing requirements; effective May 19, 2026 — [DevForum](https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166). Kids/Select rollout began May 19, 2026 in NZ, Netherlands, Australia, Indonesia; live globally June 16, 2026 — [DevForum Kids and Select global launch](https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717).
- June 17, 2026: games with a completed maturity questionnaire published before June 16, 2026 became playable again for 16+ regardless of creator Facial Age Estimation status, but FAE is still required to push updates or publish new content — [DevForum Kids and Select global launch](https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717).
- Game Details Pages stay visible when restricted by age or region; games with regional restrictions or moderation holds stay hidden — [DevForum Kids and Select global launch](https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717).

### Inferences
- Deprecated: the 2024-era label set (Minimal/Mild/Moderate/Restricted with "9+/13+/17+" style ages) and the name "Experience Guidelines". "Content May Vary" is new. The skill should not hard-code old age mappings.
- An agent can prepare a draft answer sheet by inventorying the game (violence, blood, gore, fear, crude humor, romance, gambling-like mechanics, social hangout/private spaces, free-form building, media sharing, generative AI chat, references to sensitive topics), but only the human submits it.
- Feature choices change the rating floor: adding a generative-AI NPC chat or private spaces in a hangout can push the game to 18+ and cut the audience. Flag these during release review.
- Any update that changes the content inventory must trigger a questionnaire re-check.

### Gaps
- The full list of IARC questions was not retrieved (the form is in Creator Hub behind login).
- No start date for the IARC transition was found.

## Requirements to make a game public or monetize (account verification, ID, phone, age, fees)

### Takeaway
Three tiers since May 19, 2026: personal use (anyone); 16+ and Trusted Friends (age check + good standing + account ≥2 days old); all ages incl. Kids/Select (adds ID verification or facial age estimation if under 18, 2FA, Plus/Premium for 2 months or a refundable 1,000 Robux fee, and passing an engagement-plus-safety evaluation). Several numbers (HEP threshold, expedited fee) changed during 2026 and sources conflict.

### Cited Findings
- 16+ and Trusted Friends: account in good standing, ≥2 days old, age check (facial age estimation or government ID), answer to the age-restricted content question — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).
- All ages: verify the account (facial age estimation if under 18, government ID if 18+), 2FA, and either an active Plus/Premium subscription for 2 consecutive months or a one-time refundable fee; pass the Kids and Select evaluation; full questionnaire with Minimal, Mild, or Moderate (9+) — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places); [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select).
- Eligibility is checked each time a game is published — [DevForum Apr 2026](https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166).
- Publishing fee: 1,000 Robux per game (added May 11, 2026), refunded if the game keeps 25 highly engaged players for 60 days without moderation — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places); [DevForum Apr 2026](https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166). Kids/Select page says the fee auto-refunds 90 days after the game becomes eligible (or 90 days after payment if it never does) — [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select). (Two different refund descriptions in current docs.)
- If the Plus subscription later lapses, the game stays published for all ages — [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select).
- Evaluation: trial with age-checked 16+ users; engagement benchmark of "100 unique plays from highly engaged players within a 60-day window" (HEP = account tenure, playtime in your game, and any platform spend in the last 60 days); real-time safety review; progress at Creator Hub > game > Publish Settings > Manage Audience — [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select). CONFLICT: June 2026 DevForum says 500 HEPs to enter (unchanged) and maintenance lowered July 16 from 100 to 25 HEPs over 60 days; HEP definition relaxed July 6 — [DevForum Kids and Select global launch](https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717). A search snippet of the zh-cn doc mentioned 250 (not verified) — [zh-cn Kids and Select](https://create.roblox.com/docs/zh-cn/production/publishing/kids-and-select).
- Expedited review: current docs say 50,000 Robux per game, refundable, 48-hour review, restart clock on minor-violation resubmission — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places); [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select). CONFLICT: the June 2026 announcement said 100,000 Robux and that Roblox hoped to lower it — [DevForum](https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717). Fees are forfeited only on permanent removal for severe Community Standards violations — same sources.
- Roblox Plus is the subscription for all-ages publishing; Premium counts but "will soon no longer be available" (April 2026); the previously announced Robux-spend requirement was removed; ~100,000 existing creators got 6 months of free Plus from May 19, 2026 — [DevForum Apr 2026](https://devforum.roblox.com/t/new-publishing-requirements-evaluation-process-for-games/4573166).
- Chat in Kids accounts is off by default (parent can enable after age check); Select self-declared accounts have chat off — [Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select).
- Social media links on profiles, game pages, communities and Creator Hub are viewable only by age-checked 16+ users from June 30, 2026 (was 13+) — [DevForum Kids and Select global launch](https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717).
- DevEx (cash-out): at least 13 years old, at least 30,000 Earned Robux, agree to DevEx terms; standard rate 0.0038 USD per Earned Robux from Sept 5, 2025 (0.0035 before); a U.S. 18+ rate of 0.0054 for certain purchases by U.S. age-verified 18+ players in eligible games — [Developer Exchange](https://create.roblox.com/docs/production/monetization/developer-exchange); [U.S. 18+ rate](https://create.roblox.com/docs/production/monetization/18-plus-devex-rate). Third-party guides claiming 100,000 Robux minimum / 0.0035 contradict the official page — [rolearn.dev](https://rolearn.dev/guidance/roblox-devex-requirements-2026).
- Private servers require the game to be public; enabled in Creator Dashboard > Audience > Advanced Settings; free or priced in Robux (monthly subscription); changing the price cancels all active subscriptions; cannot be combined with paid access; Plus subscribers get paid private servers free and the creator earns up to 100 Robux per subscriber per month based on time in your paid private servers — [Private servers](https://create.roblox.com/docs/production/monetization/private-servers).

### Inferences
- Release checklist must start with a human-only "creator account gate": age check done, ID verified (if targeting under-16), 2FA on, Plus/fee decided, group owner verified for group games. Agents cannot do or verify these from code; they should ask.
- Plan for a 16+-only launch window even for a kids-targeted game, since under-16 access only comes after the HEP benchmark or a paid expedited review. Launch metrics in the first weeks reflect a 16+ audience.
- Do not set a private-server price you expect to change soon after launch (price change cancels subscriptions).
- Phone verification and a minimum developer age for publishing were not found as explicit requirements in 2026 docs; the age check and ID/FAE replace them.

### Gaps
- Exact current HEP entry threshold is unresolved (100 vs 500 vs 250). Agents should tell the human to read Manage Audience in Creator Hub, which shows live progress.
- No minimum/maximum private-server price found on the page read.
- Paid access (Robux or local currency) requirements were not fetched.
- Whether Premium has been discontinued by December 2026 was not confirmed.

## Store page assets: icon, thumbnails, video, title/description, genre, devices, languages

### Takeaway
One square icon (at least 512×512) per locale; up to 10 16:9 thumbnails/videos (ideal 1920×1080); 3 video uploads per month; a custom thumbnail is required for Home recommendation impressions. All metadata must match gameplay and suit a broad audience even for a 16+ game; a fixed list of image content gets rejected.

### Cited Findings
- Icon: square, at least 512×512; one per locale; may be shown at about 150×150 so preview at that size; must pass moderation before others see it — [Experience icons](https://create.roblox.com/docs/production/publishing/experience-icons).
- Thumbnails: up to 10 images or videos per game page; 16:9, ideal 1920×1080; displayed stretched to 16:9 regardless of upload ratio; formats .jpg, .gif, .png, .tga, .bmp; auto-generated thumbnails come from Studio's camera at the last publish — [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails).
- Home page personalization: needs 2+ active thumbnails; activate 2–5; uploads under 3 MB and 1920×1080; docs report average +8.5% qualified play-through rate in testing — [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails).
- Videos: free but 3 uploads per month, rejected videos count against quota; not shown on Xbox, PlayStation, VR; approved video appears first on the page. Allowed: varied camera angles, minor post-processing, highlight sequences, in-game UI text, Roblox catalog music. Rejected: misrepresented gameplay, artificial visuals beyond what players see, real-life footage/external content, spoken audio (voice-over, narration, voice chat, lyrical music), ads or subjective claims — [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails).
- Disallowed in icons and thumbnails: age-restricted content; heavy bloodshed (realistic or not); violent contact, firearms aimed at the viewer or another character, crosshairs; horrifying characters (disfigurement, exposed organs, bleeding eyes, open wounds); toilets or depictions of excretion/vomit; gambling or casino games in use; weapons in or near schools, hospitals, theaters, offices, arenas, playgrounds — [Experience icons](https://create.roblox.com/docs/production/publishing/experience-icons); [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails).
- Metadata (icons, thumbnails, titles, descriptions) must follow Community Standards, match actual gameplay, and suit a broad audience — [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails).
- Keep key elements away from the bottom edge (player-count overlay) — [Thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails).
- Default thumbnails are ineligible for Home recommendation impressions; exposure is reduced for giveaway-led metadata, mismatched metadata/content, and non-unique games — [Discovery](https://create.roblox.com/docs/discovery).
- Basic Info holds name, description, genre — [Experience settings](https://create.roblox.com/docs/studio/experience-settings.md). Publish dialog collects icon, thumbnail, name, optional promotional text, genre, description — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).
- Search is semantic in all officially supported languages — [Discovery](https://create.roblox.com/docs/discovery).
- Songs uploaded by an ID-verified uploader who accepted the Audio Terms can appear on the game details page (toggle in Configure) — [Audio assets](https://create.roblox.com/docs/audio/assets.md).

### Inferences
- Agent-checkable items: icon file is square ≥512 and readable at 150 px; 2–5 custom 16:9 thumbnails at 1920×1080 under 3 MB; no text near bottom edge; no prohibited imagery; title/description describe real gameplay with no "free Robux"/giveaway claims and no off-platform links; every in-game feature shown in media exists.
- Video thumbnails need a quota plan (3/month including rejections): no voice-over and no licensed lyrical music.

### Gaps
- No title/description character limits or formatting rules found on the pages read.
- Icon file formats and file-size limits not stated on the icon page.
- Genre/subgenre lists and supported-device/language settings not documented on the experience-settings page read; check Creator Dashboard directly.

## Place and game settings to check before launch

### Takeaway
Settings are split across Studio Game Settings and Creator Dashboard (Configurations, Audience). Security-relevant toggles (Studio API access, third-party sales, third-party teleports) and audience/monetization toggles must be reviewed by a human; docs pages give few defaults.

### Cited Findings
- Studio Game Settings tabs: Basic Info (name, description, genre), Communication (voice chat, camera avatar animation), Permissions, Monetization, Localization, Avatar (scaling, clothing overrides); Security tab holds network, sales and teleport controls and many settings change place-file properties not visible in Studio or scripts — [Experience settings](https://create.roblox.com/docs/studio/experience-settings.md); [search summary of same page](https://create.roblox.com/docs/en-us/studio/experience-settings.md).
- "Enable Studio Access to API Services" lets Studio reach live services such as data stores — [Experience settings](https://create.roblox.com/docs/en-us/studio/experience-settings.md); [Data stores](https://create.roblox.com/docs/cloud-services/data-stores#enable-studio-access).
- "Allow Third Party Sales" and "Allow Third Party Teleports" were introduced to guard against unintended sales and cross-game teleports triggered by models or plugins; newer universes had them off by default — [DevForum announcement](https://devforum.roblox.com/t/introducing-two-game-security-settings-third-party-sales-cross-game-teleports/674209/1).
- Restricted 18+ content forces server restarts to drop non-verified players — [Content maturity](https://create.roblox.com/docs/production/promotion/content-maturity).
- Paid access and private servers are mutually exclusive — [Private servers](https://create.roblox.com/docs/production/monetization/private-servers).
- "Exclude from recommendations" toggle in Audience > Advanced Settings — [Publish games and places](https://create.roblox.com/docs/production/publishing/publish-experiences-and-places).

### Inferences
- Checklist: Studio API access OFF on the production universe after testing (prevents Studio sessions writing live DataStores); third-party sales ON only if the game sells others' assets; third-party teleports ON only if it teleports to other universes; HttpService enabled only if the code calls external URLs (and no PII sent); voice/camera settings match the questionnaire answers; max players and server fill set per place; avatar settings tested (R15/R6, scaling) with the shipped rigs; localization/auto-translation reviewed; "Exclude from recommendations" OFF at launch unless soft-launching.
- Agents can grep code for `HttpService:RequestAsync/GetAsync/PostAsync`, `TeleportService` cross-universe calls, `MarketplaceService:PromptPurchase` on non-owned assets, `loadstring`, and AI/text-generation calls, and report which settings each needs.

### Gaps
- Max players limit, server fill options, reserved slots, HTTP toggle location, and LoadStringEnabled were not documented on the settings page read; I found no current-default source.

## Analytics and launch readiness

### Takeaway
Creator Dashboard analytics covers acquisition, retention (D1/D7/D30), engagement (session time), monetization (payer conversion, ARPPU), benchmarks (100+ DAU needed), and Insights alerts. Custom events only fire from the server in published games and take up to 24 hours to show, so instrument before launch and verify in a private published test.

### Cited Findings
- Dashboards: Analytics Home (watchlist of up to 9 games, avatar items), game overview with benchmarks and weekly changes, Acquisition (new users, home recommendation conversion, play-through rate, link visits), Retention (D1/D7/D30), Engagement (average session time), Monetization (payer conversion, ARPPU, revenue), Insights (flags large DAU/new-user/revenue moves), funnel analytics — [Analytics](https://create.roblox.com/docs/production/analytics).
- Benchmark scorecards need 100+ DAU and update daily — [Analytics](https://create.roblox.com/docs/production/analytics).
- `AnalyticsService:GetPlayerSegmentsAsync()` returns runtime player segments (spending behavior, account age) — [Analytics](https://create.roblox.com/docs/production/analytics).
- `AnalyticsService:LogCustomEvent(player, eventName, value?)`; up to 100 custom events per game; event names have a much tighter cardinality limit than custom fields; daily aggregation, up to 24 hours to populate; server-only and only in published games (not from client or Studio) — [Custom events](https://create.roblox.com/docs/production/analytics/custom-events).
- Ads Manager Engagement/Qualify objective progress can be tracked in Audience Reach and Creator Analytics — [DevForum Kids and Select global launch](https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717).
- Dashboard shows a daily-updated banner when exposure is reduced for quality; appeal via Support > Discovery Content Quality > Quality Reduced Exposure — [Discovery](https://create.roblox.com/docs/discovery).

### Inferences
- First-days monitoring: play-through rate from Home, first-play bounce (<60 s and 61–180 s), D1 retention, session time, payer conversion, server error/crash output, DataStore error rates, reduced-exposure banner, HEP progress on Manage Audience, moderation messages and Content Ratings feedback.
- Because custom events need a published game and 24 h latency, do a publish to a private copy or keep the game private for a day and confirm events appear before the public flip.
- Event names must be a fixed small set (no player IDs or item IDs in names).

### Gaps
- LogFunnelStepEvent, LogOnboardingFunnelStepEvent, LogEconomyEvent, LogProgressionEvent limits were not on the pages read.
- Error report / performance dashboards were not covered on the analytics overview page.

## Rollback plan: version history, server restarts, kill switches, data migration

### Takeaway
Restoring a version does not publish it: restore (Studio or Dashboard), then publish, then restart servers ("Restart servers for updates", formerly "migrate to latest update"), preferably outdated-only with an optional 1–60 minute bleed-off. Ship risky content behind config flags so rollback is a config change, not a republish.

### Cited Findings
- Restore in Studio: Window > Version History > ⋮ > Open Local Copy > File > Save to Roblox As > overwrite. Restore in Dashboard: Creations > game > Configurations > Places > place > Version History > Restore. Restoring creates a new version and does not publish; for a public place, open in Studio, publish, restart servers — [Version history](https://create.roblox.com/docs/projects/version-history.md).
- Restart: Configurations > Server management > Restart Servers; "Restart only servers with outdated versions" recommended; "Delay server restart" 1–60 minutes for bleed-off; matchmaking to marked servers stops (invites/teleports/profile joins still work); players are auto-teleported to the new version and grouped with their old server mates — [Release game updates](https://create.roblox.com/docs/projects/update-games.md).
- Without restart, players stay on old versions until servers empty; restart when player data formats change — [Release game updates](https://create.roblox.com/docs/projects/update-games.md).
- To fully shut down and prevent reconnection, revoke public access via the audience setting — [Release game updates](https://create.roblox.com/docs/projects/update-games.md).
- `DataModel.ServerRestartScheduled` fires with `restartTime` (DateTime), `source` (`Enum.CloseReason.DeveloperUpdate` or `RobloxMaintenance`), and optional `attributes` JSON — [Release game updates](https://create.roblox.com/docs/projects/update-games.md).
- Best practice for time-sensitive updates: deploy early, hide new content behind config, flip the config to release — [Release game updates](https://create.roblox.com/docs/projects/update-games.md).
- "Migrate to latest update" was renamed "restart servers for updates"; an Open Cloud endpoint does the same — [DevForum Open Cloud Universes API](https://devforum.roblox.com/t/open-cloud-universes-api-beta/2865540?page=2); [Server Management](https://devforum.roblox.com/t/introducing-server-management/3941907).

### Inferences
- Rollback runbook: (1) note the last-good version number before launch; (2) if bad: flip kill-switch config first; (3) if code must revert: restore last-good, publish, restart outdated servers; (4) if the bad version wrote a new data format, the restored old code must still read it, so make data changes forward-compatible (version field, readers tolerate unknown fields) before launch; (5) use `ServerRestartScheduled` + `BindToClose` to save player data before restart.
- Kill switches: read flags from a source changeable without publishing (the docs say "config"; Roblox's Configs feature or a DataStore/MemoryStore key are candidates). Verify which config product exists in the current docs before prescribing one.

### Gaps
- Version retention period not stated.
- BindToClose time limit not on the page read.
- Did not fetch Roblox's Configs (live config) docs; name and API not verified here.

## Discovery basics (facts only)

### Takeaway
Recommended for You ranks with per-user averages from organically acquired users only, led by play-through rate, then first-play bounce, play days (D1, D2–7, D8–28), playtime (capped 60 min/user/day), co-play days, qualified sessions, and spend. Ads, events, notifications and updates are the other levers.

### Cited Findings
- Two stages: retrieval (engagement, retention, monetization) and ranking per user; ranking excludes users acquired via ads, curation, friends, search, social media — [Discovery](https://create.roblox.com/docs/discovery).
- Signals in rough priority: play-through rate; first-play bounce (<60 s, 61–180 s) negative; play days per user (D1, D2–7, D8–28); playtime per user (capped 60 min per user per game per day); intentional co-play days (joins, invites, private servers); qualified play sessions; spend days and Robux spent per user — [Discovery](https://create.roblox.com/docs/discovery).
- Surfaces: Home (Recommended, Continue, Friends, Sponsored, curated sorts, Standout Games, Live Events); semantic Search; Discover charts; Game Details page; experience notifications — [Discovery](https://create.roblox.com/docs/discovery).
- Content quality is reclassified on every update — [Discovery](https://create.roblox.com/docs/discovery).
- Experience events: up to 5 thumbnails and a primary event type; users can opt in to notifications — [Discovery](https://create.roblox.com/docs/discovery).
- Ads Manager: 13+ with verified email; objectives Plays, Earnings (Limited), Qualify for Kids and Select (stops when threshold met); auto-bidding reported as CPP; daily or lifetime budgets; card payments 18+, ad credits (Robux conversion irreversible); up to 10 16:9 creatives; ads show on Home and in search; review within 24 h, assets moderated within 48 h; cancel up to 6 h before start; fraud analysis 14 days after end, invalid-traffic refund 16 days after — [Ads Manager](https://create.roblox.com/docs/production/promotion/ads-manager). June 2026 announcement called it an "Engagement objective" (beta) that did not pause automatically — [DevForum](https://devforum.roblox.com/t/roblox-kids-and-select-global-launch-upcoming-updates-to-eligibility-ads-manager-and-expedited-review/4685717) (later changed per current docs).
- Ad-acquired users count for traffic and earnings but not for Recommended ranking — [Discovery](https://create.roblox.com/docs/discovery).

### Inferences
- First-minute experience matters most measurably (bounce under 60 s and 61–180 s): agents should check join-to-play time, loading, and tutorial friction before launch.
- Ads during the 16+ trial window can buy HEP progress toward Kids/Select but do not directly help organic ranking.

### Gaps
- No documented "new game boost" or Today's Picks details found.
- Update cadence effects beyond "reclassified every update" not documented.

## Legal and compliance: Terms of Use, copyright, audio licensing, privacy, Community Standards

### Takeaway
Upload only assets you have rights to; audio is private by default and must be owned or from the Roblox/partner catalog; don't build games to push players off-platform; don't collect or share personal information. A Terms of Use revision effective April 30, 2026 was reported but not verified (see Gaps).

### Cited Findings
- Audio upload: .mp3/.ogg/.wav/.flac, under 20 MB, under 7 minutes, ≤48 kHz, mono/stereo/3.0/5.1; ID-verified accounts can import 2,000 per 30 days, unverified 100; must hold legal rights; private by default, grant permission to specific experiences after moderation — [Audio assets](https://create.roblox.com/docs/audio/assets.md).
- Creator Store has over 100,000 free sound effects and music tracks from Roblox and partners — [Audio assets](https://create.roblox.com/docs/audio/assets.md). Roblox's licensed Music and SFX catalog stays public and usable in any experience — [DevForum audio privacy update](https://devforum.roblox.com/t/update-changes-to-asset-privacy-for-audio/1715717/1).
- Unverified report: Epidemic Sound tracks available in Creator Store from December 2, 2026, licensed for use on Roblox only — [mubert.com blog (secondary)](https://mubert.com/blog/roblox-epidemic-sound-music-creator-store-moments).
- Asset Privacy setting covers only Images, Decals, Meshes; Audio, Video, Models, MeshParts, Animations, Packages have their own defaults — [Asset privacy](https://create.roblox.com/docs/en-us/projects/assets/privacy).
- Community Standards: creating experiences solely to direct users off Roblox is spam; phishing links prohibited; chat filters block personal info and off-platform invitations — [Community Standards](https://about.roblox.com/community-standards). Off-platform links must use PolicyService or the social links settings, and under-13s cannot share them (secondary source, unverified) — [Roblox fandom wiki](https://roblox.fandom.com/wiki/Roblox_Terms_of_Use).

### Inferences
- Agent checks: every asset ID in the game is owned by the publishing user/group or is a Creator Store/licensed asset with permission granted to this universe (otherwise it silently fails to load for players); no commercial music uploaded without rights; no player-entered text shown to others without `TextService` filtering; no email/phone/real-name collection; off-platform links only via the social links setting; HTTP calls send no PII.
- DMCA/copyright: imitating another IP's names, logos or characters in title/icon risks takedown; flag for human review.

### Gaps
- Did not open the Terms of Use or Community Standards pages directly; wording above is from search summaries.
- A search summary said the Terms of Use were revised effective April 30, 2026 and incorporate the Community Standards, but the source URL was not captured; verify on Roblox's Terms of Use help article before citing.
- DMCA process for creators (filing and counter-notice) not researched.
- Text filtering requirements (TextService/TextChatService) were not fetched; known from engine docs but not re-verified here.
