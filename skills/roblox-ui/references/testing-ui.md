# UI test evidence

| Check | Exercise |
|---|---|
| View model | Assert formatting, sorting, eligibility and loading, empty or failed transitions with pure inputs |
| Component | Verify the expected items and states are rendered and activating a control dispatches the intended action |
| Studio | Change preferred input while a nested modal is open, remove the original invoker, scroll to the last row, then close and respawn |
| Physical device | Check touch reach, safe areas, controller navigation and readability with largest text and a long enabled locale |

Record viewport, input method, language, text preference, build and outcome. Verify one action per activation, that the covered screen never receives the input, and that rejected or late server responses leave the UI usable. Use the project's test checklist for human sign-off. For engine runner setup use `roblox-testing` when available. [Studio testing modes](https://create.roblox.com/docs/studio/testing-modes)
