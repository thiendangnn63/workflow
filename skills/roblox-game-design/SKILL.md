---
name: roblox-game-design
description: Use for Roblox new game ideation, to adopt an existing game into BOBLO, or to plan a live game update, live ops, or new content. Prepare a Gate 1 GDD or update brief.
---

# Roblox game design

## Pick a mode

- **New game.** Use [New game](references/new-game.md) to fill the [GDD template](C:/Users/PC/Documents/BOBLO/Workflow/templates/GDD.template.md).
- **Live update.** Use [Live updates](references/updates.md) to fill the [update brief](C:/Users/PC/Documents/BOBLO/Workflow/templates/UPDATE.template.md).

Read `.workflow/STATE.md` first if it exists. Review the design before the human approves Gate 1. Give each open question a default. Leave real product creation, pricing and publishing to the human.

Append one Decisions log row in `.workflow/STATE.md` for each decision or change worth remembering, with the date, who, skill name, what changed, why, and files touched. Skip formatting and routine reruns.

## New game

1. Name the target player and write what they do in seconds, finish in one session and return to do over days. Map the first 60 seconds from join through the first earned reward. Name the first input, feedback, recovery after a mistake and next goal. Set timing targets in the GDD and check them with a new player on the first playable build.
2. List unlocks with expected time to reach each. Pair every resource source with a sink. Estimate earnings and spending for a first session and a repeat session. Check duplicate grants, AFK income and any trading or conversion loops. Say what is saved, its default and which feature writes it.
3. Split the first release into exactly six features, F1–F6, in build order. Name dependencies and the interfaces they share. Give each feature a player-visible outcome, a when/then acceptance check and an out-of-scope list. Prove each feature against the features built so far. Cut side modes, extra content and systems that can wait until the core loop has been tested.
4. Plan monetization in the GDD. Name the offer, grant, player-facing entry point and effect on progress or balance. Check the unpaid route through the core loop. Send real pricing decisions to the human.
5. Put the promised action in the custom thumbnail and the opening minute. Give players a next-session goal and a reason to play together if the game supports it. A custom thumbnail is required for Home recommendation impressions. Roblox's top signals are play through rate, first play bounce rate (negative), play days per user and playtime per user. Intentional co-play days, qualified play sessions, spend days and Robux spent per user also matter. Roblox calculates signals as per-user averages for organic Recommended for You traffic. The playtime signal caps at 60 minutes per user, per game, per day. [Discovery](https://create.roblox.com/docs/discovery)
6. Instrument onboarding, repeatable progression or shop funnels, and every committed economy source and sink from day one. Add custom events for decisions the funnels and economy charts cannot answer. Start with D1 retention and average session time. Log analytics on the server in a published game. [Analytics](https://create.roblox.com/docs/production/analytics), [funnel events](https://create.roblox.com/docs/production/analytics/funnel-events), [economy events](https://create.roblox.com/docs/production/analytics/economy-events), [custom events](https://create.roblox.com/docs/production/analytics/custom-events)

## Adopt an existing game

If the live game predates this workflow, [adopt it first](references/updates.md#adopt-an-existing-game). Write a GDD from the shipped build and code. Use `BASELINE (as shipped, date)` as its status and first revision history entry. Inventory live dependencies and record a gameplay smoke run and a save/load round trip with a copied profile. Bring the scripts into the project skeleton under source control and repeat those checks. List existing systems as shipped systems. Number the first new feature F1. Save the first approved update brief as `.workflow/updates/YYYY-MM-DD-<short-name>.md`.

## Live update

1. Read the current GDD, `STATE.md` and the shipped code paths. Pull D1, D7 and D30 retention, average session time, funnel drop-off, economy sources and sinks, errors and crashes. Record dates, cohort, build and sample size where available. Name one player problem, the baseline and the metric expected to move. Mark missing evidence and state how to collect it. [Analytics](https://create.roblox.com/docs/production/analytics), [retention](https://create.roblox.com/docs/production/analytics/retention), [error report](https://create.roblox.com/docs/production/analytics/error-report), [performance](https://create.roblox.com/docs/production/analytics/performance)
2. Decide whether to tune existing mechanics or add a feature. Use as many features as the change needs, often one to three. Start an adopted game's first update at F1. If there is already numbered work, continue from the highest assigned F-number in the GDD, state or feature history. Use `.workflow/features/Fn/`. Roblox's retention guide calls smaller updates every 2–4 weeks and bigger feature updates every 2–3 months a common frequency. [Retention](https://create.roblox.com/docs/production/analytics/retention)
3. Check saved-data compatibility across server versions and rollback. Model inflation and purchasing power for existing balances. Preserve paid benefits, receipt routing for retired products and ownership checks for off-sale passes. Play the first minute for a player returning after two months. List regressions in the affected loop, saves, purchases and connected systems. See [Protect existing players](references/updates.md#protect-existing-players).
4. Plan early deployment with new content off behind an Experience Config. Define the safe default, who enables it, when a running server refreshes and how to shut it off. Let compatible older servers drain or plan an outdated-only restart. Roblox advises considering a restart when the underlying player data format changes. [Experience Configs](https://create.roblox.com/docs/production/configs), [release game updates](https://create.roblox.com/docs/projects/update-games)
5. Use Experiments for an in-game A/B test when the eligible audience can detect the expected change. Name a control, goal metric and guardrails. Keep the kill switch on a separate key because the experiment locks its config key while running. [Experiments](https://create.roblox.com/docs/production/experiments)
6. Get human Gate 1 approval on the short update brief. Create `.workflow/updates/` if needed and save the approved brief as `.workflow/updates/YYYY-MM-DD-<short-name>.md`. Amend the GDD body with the approved design and add a revision history row linking to the brief. Run development, testing, polish and release through the usual gates. Scope them to the change and its regressions.
7. Draft an experience update notification or a scheduled event for the human. Before announcing, verify the intended audience can join the new version and the config flag is on for them. Check the live build, errors, crashes and guardrails in the first 24–48 hours. Wait for the target cohort to mature before deciding whether to keep, iterate or roll back. [Experience events and updates](https://create.roblox.com/docs/production/promotion/experience-events)
