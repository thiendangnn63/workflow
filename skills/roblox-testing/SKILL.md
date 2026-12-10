---
name: roblox-testing
description: Design and run Roblox Luau tests across Lune, Jest Roblox, Studio playtests, and isolated Open Cloud engine checks. Use when adding test seams, choosing a test environment, or integrating a runner into CI.
---

# Roblox testing

Use `roblox-development` to identify the target place and Studio mode. Choose the lowest test tier that can observe the behavior. Report the command, revision, environment, test count, result and any outstanding evidence.

Append one Decisions log row in `.workflow/STATE.md` for each decision or change worth remembering, with the date, who, skill name, what changed, why, and files touched. Skip formatting and routine reruns.

## Choose a tier

| Behavior | Environment | Evidence |
|---|---|---|
| Pure rules, transformations, validators, retry decisions and migrations | Lune | Deterministic assertions with fake clocks, RNG or storage |
| Instances, engine API integration and component trees | Jest Roblox in a verified engine runner | A suite that loads in the intended runtime and produces the expected process or task result |
| Real player input, replication, physics, devices and feel | Studio player sessions and physical devices as needed | Observed outcomes in the relevant client/server contexts and human sign-off where required |

- In the BOBLO skeleton, `lune run check` runs formatting, lint, a Rojo build and Lune specs from `tests/*.spec.luau`. Check the script in the target checkout and read its reported test count. The current Lune runner exits successfully with zero tests, and the check script skips engine tests. Keep Lune test modules loadable outside Roblox by injecting effects and using dependencies with filesystem-compatible entry points.
- For new Jest Roblox wiring with Wally, resolve a compatible set of `roblox/jest` and `roblox/jest-globals` dev dependencies and commit the verified lockfile. Import test APIs explicitly from `JestGlobals`. Keep DevPackages, mapped Jest specs and test-only properties in a separate test build. Inspect both generated artifacts when changing test mappings. Verify that the actual harness invokes `runCLI` with the intended roots and propagates both rejected runs and unsuccessful results.
- Before treating an engine runner as a gate, exercise a passing spec, a deliberately failing spec, zero discovered tests and an infrastructure error on a fresh checkout. Assert `numPassedTests > 0` as well as success, because `numTotalTests` also counts skipped and todo tests. Use a trusted workflow and scoped credentials for any hosted lane. Keep the ordinary `lune run check` job secret-free.
- For Open Cloud Luau Execution, use an authorized private test universe, a verified place ID and the exact staged `version_id`. Run the test entry explicitly because place scripts do not start automatically. Cloud execution has no physics simulation and can call real cloud-backed DataStores. Use fakes for external effects by default. Serialize runs that write to a shared target, verify required scopes for the chosen runner and mode, and retry only documented transient failures within a bound.
- Use Studio test tools or MCP where available to drive gameplay, add clients and observe replication. A component callback assertion covers the callback. Verify pointer, gamepad focus, touch, and feel in a player session or on the target hardware. Leave `[human]` checks for the assigned human reviewer.

See [Jest Roblox getting started](https://github.com/Roblox/jest-roblox/blob/master/docs/docs/GettingStarted.md), [Luau Execution](https://create.roblox.com/docs/cloud/reference/features/luau-execution), and [StudioTestService](https://create.roblox.com/docs/reference/engine/classes/StudioTestService).
