---
name: roblox-ui
description: Build and test Roblox HUDs, menus, shops and modals across touch, keyboard and gamepad. Use for responsive ScreenGui layout, safe areas, cross-input focus, shared UI components, accessibility or localization.
---

# Roblox UI

**Builds on `roblox-development`; read it first.** That skill already covers finding the Studio target, test modes, Device Simulator for touch and viewport, Studio testing APIs, and "drive the actual UI when testing". This skill adds the UI rules it lacks. Every rule is written against the Instance properties the UI ends up with, so it holds whether the project renders with React Luau, Vide or plain Instances.

## When to use

- Any new or changed ScreenGui, HUD element, menu, shop, inventory, modal, toast or prompt.
- Bugs such as: UI under the top bar or a notch, buttons behind the thumbstick or jump button, text clipped at large text size or in another language, gamepad can't reach a button, B closes the menu and also fires a gameplay action, UI disappears or duplicates after respawn.
- Choosing the UI framework, theme owner or shared component set for a game.

Not for: server-side validation of what a button requests (see `roblox-development` and the networking skill), 3D world UI performance budgets (performance skill).

## Framework and dependencies

Use the framework recorded in the game's `.workflow/STATE.md` or already used by the affected screens. For a new React Luau project, prefer the official `roblox/react` and `roblox/react-roblox` Wally packages. Plain Instances and Vide also fit this workflow.

- Keep the React runtime, renderer and test renderer compatible. Verify what the affected tree actually imports and check `wally.lock` after changing dependencies. Keep one React runtime per rendered tree. See [components and theming](references/components-and-theming.md).
- Append one Decisions log row in `.workflow/STATE.md` for each decision or change worth remembering, with the date, who, skill name, what changed, why, and files touched. Skip formatting and routine reruns.

## Rules

**Layout and safe areas** ([devices-and-layout.md](references/devices-and-layout.md))
1. Size containers with Scale plus constraints (`UIAspectRatioConstraint`, `UISizeConstraint`). Use pixel Offset only for small fixed gaps and strokes. A size or aspect constraint on a child of a `UIListLayout` overrides the layout's sizing, so expect that.
2. Leave interactive ScreenGuis on `ScreenInsets = CoreUISafeInsets` (the default). Use `None` only for full-bleed, non-interactive backgrounds. CoreUISafeInsets already clears the Roblox top-bar controls and cutouts, so don't also subtract a top-bar height you computed yourself.
3. Never hardcode a top-bar size. Read `GuiService.TopbarInset` and listen to `GetPropertyChangedSignal("TopbarInset")` only for UI that sits beside the Roblox controls (or use `ScreenInsets = TopbarSafeInsets`). The control width changes at runtime.
4. Keep the bottom-left and bottom-right corners clear on touch devices, because the default thumbstick and jump button live there. Put frequent buttons within thumb reach.
5. Touch targets are at least **44 px** of `AbsoluteSize` at the smallest phone profile. This is a BOBLO design target copied from the size of Roblox's own controls, not a platform rule.
6. Use `ViewportDisplaySize` to classify screen size (Large ≈ TV-sized) for layout. Use `PreferredInput` for navigation and glyphs. Neither one tells you the platform.
7. Persistent UI lives in a ScreenGui with `ResetOnSpawn = false` that is either a *direct* child of StarterGui or created by script in PlayerGui. A ScreenGui nested in a Folder still resets. Layer overlays with `DisplayOrder`.

**Input** ([input-and-focus.md](references/input-and-focus.md))
8. Switch layout, prompts and glyphs on `UserInputService.PreferredInput`. Call the handler once, then on `GetPropertyChangedSignal("PreferredInput")`. Don't switch on `LastInputType`, which flips on stray events and makes the UI flicker.
9. Prefer the Input Action System (`InputContext` / `InputAction` / `InputBinding`) for new bindings where compatible with the target place. Provide a path for each supported input. A touch binding can be a GuiButton set as `InputBinding.UIButton`.
10. Use explicit contexts for gameplay, menus and blocking modals where the game uses IAS. Suppress actions owned by the covered UI or gameplay while a blocking modal is open. Use higher `Priority` and `Sink = true` for overlapping bindings. Test legacy input bindings separately if the game still uses them.
11. `InputAction.StateChanged` fires only when the action's state changes. An analog binding on a `Bool` action fires on crossing `PressedThreshold` or `ReleasedThreshold`; `Direction1D` and `Direction2D` actions fire when the number or `Vector2` changes. Nothing fires while the value holds steady. When the behaviour needs continuous sampling (held stick, camera), read `GetState()` every frame or simulation step.

**Gamepad focus** ([input-and-focus.md](references/input-and-focus.md))
12. Every interactive element must be reachable with D-pad or stick plus A (select) and B (back).
13. When a menu opens and `PreferredInput` is Gamepad, set `GuiService.SelectedObject` to its default button. Also set it when the input switches to Gamepad while the menu is open.
14. Modals trap focus: the root has `SelectionGroup = true` and all four `SelectionBehavior*` set to `Stop`. On close, restore the previous `SelectedObject` only if it still exists and is visible, and otherwise focus the next modal down or nothing. Nested overlays form a stack.
15. Set `Selectable = false` on decorative buttons and images. Set `NextSelection*` only where automatic navigation picks the wrong element.
16. Gamepad glyphs come from `UserInputService:GetImageForKeyCode()` or the action's `PreferredBinding`. `InputActionLabel` is still beta, so use it only after checking that it is out of beta and publishable on the target clients.

**Components and theme** ([components-and-theming.md](references/components-and-theming.md))
17. Each rendered tree has one theme owner: either a typed tokens module (fits React or Vide) or native UI Styling (a StyleSheet with `$Token` attributes and a StyleLink), picked to match the game's rendering layer. Components never hardcode Color3, Font or TextSize. With React, don't set a property from props that a StyleSheet also sets.
18. Build screens from the shared kit, not one-off frames: Button variants, IconButton, Panel, Modal (focus trap and Close binding), Toast queue, keyed List/Grid, InputHint. Components take `Size` and `LayoutOrder` from the parent and never position themselves absolutely.
19. Show loading, empty, failure and pending-action states where relevant. Disable a pending mutation control while waiting and define how it recovers from a rejection, timeout or close. Keep duplicate protection in the authoritative handler as well.
20. Layout primitives: use UIListLayout flex (`UIFlexItem`) before writing layout code. Use UIStroke `StrokeSizingMode` instead of stroke-scaling scripts. Use `UIDragDetector`, not the deprecated `Draggable`. Use CanvasGroup only for short whole-panel fades or tints, never as a default wrapper or around a list that resizes.

**Accessibility and localization** ([accessibility-and-localization.md](references/accessibility-and-localization.md))
21. Body and button text uses a fixed TextSize from the theme with `AutomaticSize` and `TextWrapped`, so it grows with `GuiService.PreferredTextSize` and longer translations. `TextScaled` ignores PreferredTextSize, so keep it for big display numbers only, with `UITextSizeConstraint.MinTextSize` ≥ 9.
22. Honour `PreferredTransparency` (scale background transparency by it) and `ReducedMotionEnabled` (zero-time tweens or fades instead of motion). Listen for changes to both.
23. Never use colour alone to carry meaning. Pair it with an icon, shape or text.
24. Keep `AutoLocalize` on for UI text and off for player names and live numbers. Bake no text into images. Translate script-built strings through a Translator from `LocalizationService:GetTranslatorForPlayerAsync` (it yields and can error, so call it in pcall).

**Testing** ([testing-ui.md](references/testing-ui.md))
25. Put UI logic (formatting, sorting, eligibility, view-models) in pure modules with Lune specs so `lune run check` covers them.
26. Component render and callback tests need the Roblox engine (Jest Roblox with `react-test-renderer`). Label them as tree and callback tests. They don't prove real pointer, focus or gesture behaviour.
27. Layout, safe areas, reachability, largest text, longest locale and feel are `[human]` items in `TEST_CHECKLIST.md`. Run the device matrix in Device Simulator and the Controller Emulator first, then record what a human must still check. Never tick `[human]` items.

## Platform status to check before relying on it

| Feature | Status (Dec 2026) | Source |
|---|---|---|
| Input Action System | Full release 11 Jun 2026 | [DevForum](https://devforum.roblox.com/t/full-release-input-action-system-ias-newly-converted-player-scripts/4678416) |
| IAS PlayerScripts default-on / legacy removed | **Estimates**: early 2027 / mid 2027. Old input-sinking patterns and PlayerModule forks may break | same post |
| InputActionLabel | **Beta** (File > Beta Features) | [IAS docs](https://create.roblox.com/docs/input/input-action-system.md) |
| UI Styling / StyleQuery / Styling Transitions | Full release Jan / May / Jul 2026 | [Styling docs](https://create.roblox.com/docs/ui/styling.md) |
| UIListLayout flex | Verify on the intended clients, including VR when supported | [DevForum](https://devforum.roblox.com/t/flex-features-for-uilistlayout-client-release/3096190) |
| `roblox/react` on Wally | Package names confirmed; latest version **not verified**, so resolve it with `wally install` | [Wally index](https://github.com/UpliftGames/wally-index/tree/main/roblox) |

## Common mistakes

| Mistake | Fix |
|---|---|
| Pixel-sized frames, or a hardcoded 36 px top bar | Scale + constraints; CoreUISafeInsets; TopbarInset only for top-bar UI |
| Subtracting TopbarInset inside a CoreUISafeInsets ScreenGui | Double offset. Let the insets do it |
| `TextScaled` on body text | Fixed TextSize + AutomaticSize + TextWrapped |
| New ContextActionService code | Input Action System |
| Menu opens with no focus on gamepad, or focus escapes a modal | SelectedObject on open; SelectionGroup + Stop |
| B closes the modal and also jumps or attacks | Disable the gameplay context while open; Sink on the modal context |
| Listening to `StateChanged` for a held stick | Read `GetState()` per frame |
| A renderer and its components or hooks load different React copies | Verify the dependency graph of the affected tree |
| UI vanishes on respawn | `ResetOnSpawn = false` on a direct StarterGui child or script-made ScreenGui |
| Treating a passing react-test-renderer spec as proof that gamepad or touch works | Device Simulator / Controller Emulator pass, then a `[human]` item |
| Making optional items (InputActionLabel, React Testing Library Lua, StyleQuery) required | Keep them optional; check status first |

## References

- [devices-and-layout.md](references/devices-and-layout.md): device matrix, scaling, insets, top bar, touch zones, console.
- [input-and-focus.md](references/input-and-focus.md): PreferredInput, IAS contexts, gamepad focus, and a reference modal stack.
- [components-and-theming.md](references/components-and-theming.md): framework packages, React Luau pitfalls, the shared kit, theme owners, primitives.
- [accessibility-and-localization.md](references/accessibility-and-localization.md): text size, transparency, motion, colour, translation.
- [testing-ui.md](references/testing-ui.md): what to automate, what stays human, the device matrix checklist.
