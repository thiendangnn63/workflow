# New game

Work in the [GDD template](C:/Users/PC/Documents/BOBLO/Workflow/templates/GDD.template.md). Use these checks before Gate 1.

## Check the design

- Write the loop as action, feedback, reward and next choice. Do this for the next few seconds, the rest of the session and the next visit. Put an observable milestone at each scale.
- Sketch the first minute in order. Start the clock at join. Name what players first see, what they press, what confirms a correct action and how they recover from a miss. On the first playable build, check the first reward and the next goal with a fresh profile on the smallest supported screen.
- Give every resource source a sink with a cost and a reason to use it. Estimate earnings per loop and loops to the first unlock. Calculate the wallet after a normal first session and after an unusually long one. Test rejoin during a grant, repeated claims and idle farming. If trading or conversion is in scope, check that a round trip cannot create value.
- Give F1–F6 a build order, named owners for saved fields, and shared interface inputs and outputs. For each feature, ask which earlier feature it calls and what a tester can observe with every later feature absent. When a later feature extends a transaction, define the earlier feature's hook and who owns the final commit. Put setup and support work under the feature that uses it. Cut whole mechanics before cutting feedback, save safety or basic input support.
- Pair the thumbnail promise with the first playable action. Choose which early exit the first-minute design should reduce. Give players a session goal they can finish and a visible goal to resume. If friends can play together, test joining a friend and finishing the same objective.
- Keep the offer in the design from the start. Say when the player sees it, what entitlement or grant it gives, and how the free path reaches its milestones. Hand any real price or product setup to the human. See the [monetization skill](../../roblox-monetization/SKILL.md).

## Specify day-one events

- Use `AnalyticsService:LogOnboardingFunnelStepEvent` for first-run milestones and `LogFunnelStepEvent` for recurring paths such as an upgrade or shop visit. Give each step a number, a stable name and the server condition that completes it. Define what counts as an attempt and what the dashboard denominator should be. [Funnel events](https://create.roblox.com/docs/production/analytics/funnel-events)
- Use `LogEconomyEvent` with `Source` or `Sink` after a successful balance change. Record resource, amount, resulting balance and transaction type. Keep a separate step for opening the shop if you need to measure abandoned attempts. [Economy events](https://create.roblox.com/docs/production/analytics/economy-events)
- Use `LogCustomEvent` for a specific unanswered question, such as how long a completed first job took. Define the unit, trigger and expected count in a test run. Funnel, economy and custom events are sent from the server in published games. Check event counts in an authorized published test environment. [Custom events](https://create.roblox.com/docs/production/analytics/custom-events), [funnel events](https://create.roblox.com/docs/production/analytics/funnel-events), [economy events](https://create.roblox.com/docs/production/analytics/economy-events), [event validation](https://create.roblox.com/docs/production/analytics/event-types)
- Budget for 10 funnels, 100 steps per funnel, 100 custom event names and three custom fields per event. Dashboard event entries roll off 90 days after their last received data. The limits table lists 10 economy resource types. The Economy guide says the dashboard can add up to five currencies. Verify tracking and chart availability for the target experience before relying on a count. [Event tracking limits](https://create.roblox.com/docs/production/analytics/event-types#event-tracking-limitations), [Economy dashboard](https://create.roblox.com/docs/production/analytics/economy-events#use-economy-to-grow-your-game)

## Worked example

In Canal Courier, take a parcel, steer through a short canal and dock for a payout. Spend a session finishing four jobs to buy a hull. Return on later days to finish the next parcel route and fill the route log.

- **First 60 seconds.** See the dock and parcel by 10 seconds, take the parcel by 20, steer through the marked buoy by 40 and dock for 10 tickets by 60. A missed buoy points back to the marker and keeps the parcel. Show the 40-ticket hull after the payout.
- **Economy.** Four jobs at 10 tickets each buy the first 40-ticket hull and leave a zero balance. A repeat session of four jobs and a 30-ticket hull repaint leaves 10 tickets. Assign each completed job a single grant. Check that overlapping dock triggers or a reconnect cannot grant it twice. Require an active parcel and a completed route for payment.
- **First release.** Ship one canal, two parcel routes and one hull tier. Defer trading, extra canals and races. Show the starting canal and parcel boat in the thumbnail.
- **Offer.** Plan a cosmetic pennant at the dock after the first job. Give it no speed bonus. Leave its price for the human and check that the free hull remains reachable in four jobs.

| Feature | Depends on | Acceptance check |
|---|---|---|
| F1 Boat controls | — | When the player steers through the marked buoy on touch, the boat turns and the buoy confirms passage. |
| F2 Parcel job | F1 route markers | When a player docks with an active parcel after passing the marker, the job completes once. |
| F3 Ticket wallet | F2 job completion | When the same completion is submitted twice, the wallet goes from 0 to 10 tickets once and loads at 10 after rejoin. |
| F4 Hull shop | F1 boat model, F3 wallet debit | When a player with 40 tickets buys the first hull, the balance becomes 0 and the hull can be equipped after rejoin. A later repaint costs 30 tickets. |
| F5 Route log | F2 route and completion, F4 hull ownership | When a player equips the first hull and revisits the dock, the log offers the second route and preserves earlier completions. |
| F6 Pennant offer | F1 boat model, F2 first completion | When the first job finishes, the pennant offer becomes available. A mock entitlement equips the pennant without changing boat speed. |

- **Events to check.** Onboarding steps are spawn ready, parcel picked up, buoy passed and first payout. The recurring hull shop funnel starts on shop open and ends on committed purchase. Check one 10-ticket Source for the first job and one 40-ticket Sink for the hull. Use a custom event with seconds from join to first payout. Compare first-payout completion with D1 and average session time.
