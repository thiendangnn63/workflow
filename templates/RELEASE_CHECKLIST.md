# Release checklist: <Game name>

Agents prepare everything. `[human]` items need the Creator Dashboard, money or the final click.

## Monetization
- [ ] [human] Game Passes and Developer Products created on the Creator Dashboard
- [ ] All product and pass IDs in one config module, matching the dashboard
- [ ] Prices match the GDD
- [ ] `ProcessReceipt` is idempotent: a purchase is granted exactly once, even on retry or server crash (tested)
- [ ] Game Pass ownership checked on join and on purchase
- [ ] Purchase prompts appear only where the GDD says

## Data
- [ ] Schema version recorded
- [ ] Migration from every earlier version tested
- [ ] Backup and rollback plan written in `STATE.md`

## Compliance
- [ ] [human] Experience questionnaire filled in; maturity label correct
- [ ] All player-entered text goes through text filtering
- [ ] No content that breaks Roblox community standards

## Store page
- [ ] [human] Icon uploaded
- [ ] [human] Thumbnails uploaded
- [ ] Description, genre and supported devices written (agent drafts, human posts)
- [ ] [human] Social links

## Place settings
- [ ] Permissions (who can edit, who can join)
- [ ] Private servers on/off as intended
- [ ] Max players matches the GDD
- [ ] Streaming settings as tested in polish
- [ ] API services and HTTP access only where needed

## Analytics
- [ ] Funnel events fire: join, tutorial done, first purchase, session length
- [ ] Error reporting in place

## Final run
- [ ] `lune run check` green on the exact commit being published; commit tagged `v<version>`
- [ ] [human] Gate 5: published (date, version)
- [ ] Smoke test on the live place after publishing

## First 24–48 hours
- [ ] Error logs checked
- [ ] Analytics checked against expectations
- [ ] Hotfixes go through a short version of the feature loop
