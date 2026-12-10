---
name: roblox-release
description: Prepare Roblox release candidates, publishing and audience checks, store assets, launch verification, and place rollback plans. Use for private staging, launch readiness, or an update to a live experience.
---

# Roblox release

Use the project's release checklist and `.workflow/STATE.md` where present. In BOBLO the human owns the public publish, spending, content questionnaire answers and `[human]` sign-off. Prepare the artifacts, evidence and handoff for that owner.

Append one Decisions log row in `.workflow/STATE.md` for each decision or change worth remembering, with the date, who, skill name, what changed, why, and files touched. Skip formatting and routine reruns.

## Prepare the candidate

1. Record the repository commit, build output and owner, universe ID, start place and other affected place IDs. Map each place to its build file, expected version, and current known-good version. Run the normal build gate on that revision and smoke-test the candidate in an authorized private experience with isolated stores. Confirm exact place/version in a hosted run when applicable.
2. Check permissions, join access, target devices, place transport and teleports, max players, private servers, streaming and use of API services. Test an old and new server version together if they share saved data or teleport links. Verify purchase paths, text filtering and asset licenses. Check analytics and errors on the candidate so the owner can monitor the release by version.
3. Verify current audience eligibility in the target owner's Creator Dashboard and compare it with Creator Hub. Use the actual game content to prepare questionnaire evidence and note any answer affected by a feature change. Record any account or group requirements, approval, review, fee or refund terms shown for that target. [Publisher and audience rules](https://create.roblox.com/docs/production/publishing/publish-games-and-places), [Content Ratings questionnaire](https://create.roblox.com/docs/production/promotion/content-ratings)
4. Prepare accurate title, description, supported devices and localized metadata where applicable. Preview the square icon at 512×512 and at a smaller size. Prepare 16:9 thumbnails, ideally 1920×1080, and verify cropping, licensing and moderation status. [Icons](https://create.roblox.com/docs/production/publishing/experience-icons), [thumbnails](https://create.roblox.com/docs/production/publishing/thumbnails)

## Verify the release and rollback path

- Track a saved place version, a published place version and intended audience access as distinct facts. Confirm each in the relevant Studio view, dashboard or API result. Open Cloud place publishing updates an existing target and can return an asynchronous operation. Confirm completion and the resulting version before relying on it. [Open Cloud place publishing](https://create.roblox.com/docs/cloud/guides/usage-place-publishing)
- For the owner, document release order, smoke checks with a permitted audience account, metrics, and conditions for stopping or rolling back. Name the prior version of each place, how to restore and publish it, and when to restart outdated servers after assessing the impact. Restoring via Version History creates a new version. Existing servers can keep running their previous version until drained or restarted. [Version History](https://create.roblox.com/docs/projects/version-history), [release game updates](https://create.roblox.com/docs/projects/update-games)
- Treat data recovery separately from restoring a place. Check schema compatibility and preserve legitimate progress and paid grants made after rollout. If the game has a kill switch, test its default, activation, clearing and propagation in staging. Once the owner releases, verify the intended audience and version and watch errors, joins, funnels and receipt failures during the agreed window. [Experience Configs](https://create.roblox.com/docs/production/configs), [observability](https://create.roblox.com/docs/production/analytics/observability)
