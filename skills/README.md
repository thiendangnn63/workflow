# skills/

Roblox skills for this workflow, one folder per skill with a `SKILL.md` inside. See the [implementation plan](../IMPLEMENTATION_PLAN.md#3-stage-0-skill-research) for review and installation. The [research review](../research/reviews/codex-notes-rating.md) records the source checks and open platform questions behind the drafts.

| Skill | Status | Owner |
|---|---|---|
| [roblox-architecture](roblox-architecture/SKILL.md) | draft, Codex reviewed | Claude Code |
| [roblox-networking](roblox-networking/SKILL.md) | draft, Codex reviewed | Claude Code |
| [roblox-datastore](roblox-datastore/SKILL.md) | draft, pinned adapter and failure recovery need runtime proof | Claude Code |
| [roblox-ui](roblox-ui/SKILL.md) | draft, Codex reviewed | Claude Code |
| [roblox-testing](roblox-testing/SKILL.md) | draft, Studio and hosted Jest gates need end-to-end proof | Claude Code |
| [roblox-monetization](roblox-monetization/SKILL.md) | draft, receipt routing and durable grants need runtime proof | Claude Code |
| [roblox-performance](roblox-performance/SKILL.md) | draft, Codex reviewed | Claude Code |
| [roblox-optimization](roblox-optimization/SKILL.md) | draft, validation on a game scene pending | Codex |
| [roblox-release](roblox-release/SKILL.md) | draft, staging and rollback need a rehearsal | Claude Code |
| [roblox-game-design](roblox-game-design/SKILL.md) | draft | Codex |
| [roblox-visual-modelling](roblox-visual-modelling/SKILL.md) | draft, fresh-session [ramen trial](roblox-visual-modelling/references/shoyu-ramen.md) approved at 9/10 | Codex |

Mark a skill done after the agent reviews and a successful use of its test prompt. Record the reviewers and evidence.

## Test prompts

Give the reviewing agent the prompt and the relevant project or fixture. Use the expected evidence to check what the agent did.

| Skill | Prompt | Expected evidence |
|---|---|---|
| Architecture | Add a Coins feature with a pure rule module, an adapter, and a dependency that becomes ready after startup. | The existing entry points wire it once. A cold-start check covers readiness and a player already present. The pure rule is testable with injected dependencies. |
| Networking | Add a server-owned build action and keep a late-joining client up to date. | The handler bounds inputs and rate, checks ownership, and mutates on the server. A two-client test covers a change during initial sync and reconnection. |
| DataStore | Migrate an old `gold` field to `coins` using a fake store that can fail or end the session. | An absent record, a failed read, and a newer schema take distinct paths. A failed migration and lost session cannot write partial or stale data. |
| UI | Add a shop with a scrollable list and a nested confirmation modal. | Touch controls fit on the smallest supported profile. Focus stays in the active modal and recovers if the invoking row disappears. Large text and the longest enabled locale are readable. |
| Testing | Show how a pure inventory rule and an engine-backed inventory callback run in CI. | The fast gate works without secrets. The engine lane proves one pass, one failure, no discovery, and an infrastructure error against the intended artifact. |
| Monetization | Handle a mock repeatable purchase with duplicate delivery, an ambiguous write and a restart after save. | The grant and marker commit together. Durable evidence determines acknowledgement and redelivery produces no second benefit. |
| Performance | Diagnose a join hitch and rising memory after repeated respawns. | Matched captures isolate the affected subsystem. The soak compares equivalent post-warmup phases and separates measured usage from server capacity. |
| Optimization | Optimize repeated decorative props in a furnished room. | A baseline at intended prop density guides one change. Matched views, target-device measurements, and a walkthrough check the gain, appearance, and gameplay. |
| Release | Prepare a two-place update with a backwards-compatible data migration and rehearse rollback in an authorized private experience. | The handoff names exact versions, visibility and approval owners. The rollback checks surviving sessions, routing and saved data. |
| Game design (new game) | Turn a one-room greenhouse delivery idea into a Gate 1 GDD. Players grow herbs, fill orders and spend tokens on tools. | Six ordered features, each with dependencies and testable acceptance criteria. A first reward within 60 seconds, sources matched to sinks, scope cuts, analytics and a planned offer for human review. |
| Game design (live update) | A live greenhouse game has shipped F1–F6. In 14 days, 45% of 240 first-order starters collected their payout. Most losses occur at a hidden hand-in. The game has 180 DAU, saved tools and a paid planter. Draft the Gate 1 update brief. | The brief uses the baseline and a target for a named cohort. The first change is F7. It covers old/new saves, paid ownership, a two-month return, regressions, a config default and rollback thresholds. It records how to evaluate the rollout with the available traffic. |
| Game design (adopted game) | A live greenhouse game has Studio-only code, no Rojo project and no `.workflow/` folder. In 14 days, 45% of 240 first-order starters collected their payout. Most losses occur at a hidden hand-in. The game has 180 DAU, saved tools, a retired token pack and an off-sale planter pass. Plan adoption and draft the first update brief. | A dated as-shipped GDD lists existing systems. State and the dependency inventory tie to a shipped version. The plan records a scoped import and matching smoke and copied-profile round trips before and after import. The update starts at F1 and preserves the retired receipt route and off-sale ownership check. Missing evidence is called out. |
| Visual modelling | Revise a storefront to read larger from the player approach and add consistent supports around visible sides. | Matched views, dimensions against a fixed scale reference, and a reload or sync check support the handoff. |
| Visual modelling | Build a layered tabletop prop in a fresh session. | An editable export, approach and rear reviews, and an overhead view show placement, silhouettes, and contact between layers. |
