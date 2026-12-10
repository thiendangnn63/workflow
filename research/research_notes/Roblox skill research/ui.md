# Roblox game UI across phone, tablet, PC and console (state as of Dec 2026)

Scope note: the existing skill `C:/Users/PC/.claude/skills/roblox-development/SKILL.md` and its three references (programming.md, studio.md, field-notes.md, 76 lines in total) have almost nothing on UI. The only UI-relevant lines are "use Device Simulator for touch/orientation/viewport layout" and "drive the actual UI when testing" (studio.md). Nothing there is wrong. What is missing is everything below: scaling, safe areas, input switching, gamepad navigation, frameworks, theming, primitives, accessibility, localisation and UI testing. Its field notes link Studio testing APIs and Device/Network Simulator posts. A UI skill should reuse those links, not duplicate them.

## 1. Scaling across devices (Scale vs Offset, constraints, safe areas, top bar, touch targets)

### Takeaway
Size with Scale plus constraints (UIAspectRatioConstraint, UISizeConstraint, UITextSizeConstraint with min ≥ 9), use AutomaticSize for content-driven boxes, and lay out against ScreenGui.ScreenInsets (default CoreUISafeInsets) and GuiService.TopbarInset. Never hardcode top-bar pixel offsets: the top bar was redesigned in Oct 2024 and its reserved width changes at runtime. Roblox's own controls are 44 px, which is a sound minimum touch target.

### Cited Findings
**Scale/Offset/AnchorPoint**
- UDim2 Scale is a fraction of the parent's size on that axis, Offset is fixed pixels, and the two add. AnchorPoint defaults to (0,0). (0.5,0.5) centres the element, and size changes grow outward from the anchor. — [Position and size](https://create.roblox.com/docs/ui/position-and-size)
- In a ScreenGui with default ZIndexBehavior, children render above parents, and ZIndex orders siblings. — [Position and size](https://create.roblox.com/docs/ui/position-and-size)
- UIListLayout, UIGridLayout, UITableLayout and UIPageLayout override the Position and Size of the children they control. — [Position and size](https://create.roblox.com/docs/ui/position-and-size)
- Default mobile controls sit in the bottom-left and bottom-right corners, so keep important info and virtual buttons out of those areas. Keep frequent buttons within thumb reach, and remember reach differs on phone and tablet (40% from the top is reachable on a phone but hard on a tablet). Place custom buttons relative to the jump button (example: AnchorPoint (1,1), Position offset -20 px). Prefer ProximityPrompt to permanent buttons for contextual actions. — [Position and size](https://create.roblox.com/docs/ui/position-and-size)

**Size modifiers**
- UIScale multiplies the parent's AbsoluteSize, including child UIStroke and UICorner. Docs suggest it for design-time zoom and for tweening hover effects. — [Size modifiers](https://create.roblox.com/docs/en-us/ui/size-modifiers)
- AutomaticSize (None/X/Y/XY) treats Size as a minimum on enabled axes and grows away from the AnchorPoint. With TextWrapped and AutomaticSize Y, text boxes grow vertically. ScrollingFrame uses AutomaticCanvasSize instead. — [Size modifiers](https://create.roblox.com/docs/en-us/ui/size-modifiers)
- UISizeConstraint (MinSize/MaxSize) and UIAspectRatioConstraint (AspectRatio = width/height, default 1) both **override** a parent UIListLayout's sizing. Setting AspectRatio 1 stops square images such as avatar thumbnails from stretching. — [Size modifiers](https://create.roblox.com/docs/en-us/ui/size-modifiers)
- UITextSizeConstraint (MinTextSize/MaxTextSize) applies with TextScaled. The docs say not to set MinTextSize below 9. — [Size modifiers](https://create.roblox.com/docs/en-us/ui/size-modifiers)

**Safe areas and insets**
- `ScreenGui.ScreenInsets` defaults to `CoreUISafeInsets`. Values:
  - `None`: only for non-interactive backgrounds.
  - `DeviceSafeInsets`: avoids notches and cutouts only.
  - `CoreUISafeInsets`: avoids cutouts and Roblox core UI such as top-bar buttons. Recommended for any interactive or important UI.
  - `TopbarSafeInsets`: fits the ScreenGui into the strip beside the Roblox controls, flexing horizontally. Its rect is `GuiService.TopbarInset`.
  — [ScreenInsets enum](https://create.roblox.com/docs/reference/engine/enums/ScreenInsets.md); [On-screen containers](https://create.roblox.com/docs/en-us/ui/on-screen-containers.md)
- ScreenGui still exposes `ClipToDeviceSafeArea`, `DisplayOrder`, `IgnoreGuiInset`, `SafeAreaCompatibility` and `ScreenInsets`. None is marked deprecated on the class page. — [ScreenGui](https://create.roblox.com/docs/reference/engine/classes/ScreenGui)
- `GuiService:GetGuiInset()` returns top-left and bottom-right insets and applies only to ScreenGuis with IgnoreGuiInset=false. `GuiService:GetInsetArea(screenInsets)` exists. `TopbarInset` is a dynamic Rect, so listen with GetPropertyChangedSignal. — [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService.md)
- In a ScreenGui, AbsolutePosition's origin is the bottom-left of the Roblox top bar, not the screen corner. — [GuiBase2d](https://create.roblox.com/docs/reference/engine/classes/GuiBase2d.md)
- Known bug report: TopbarSafeInsets incorrect on (emulated) consoles. — [DevForum bug](https://devforum.roblox.com/t/screenguiscreeninsets-topbarsafeinsets-is-incorrect-on-consoles/4111410)
- `DisplayOrder` layers ScreenGuis (modals higher). `ResetOnSpawn` defaults to true. Only a *direct* StarterGui child with ResetOnSpawn=false survives respawn; one nested in a Folder resets anyway. `StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.X, false)` hides default UI, and `GuiService.TouchControlsEnabled=false` hides the thumbstick and jump button. — [On-screen containers](https://create.roblox.com/docs/en-us/ui/on-screen-containers.md)

**Top bar redesign (2023 beta → live 15 Oct 2024)**
- The Studio beta "Updated Roblox Controls" introduced `GuiService.TopbarInset`. — [Studio Beta for Experience Controls](https://devforum.roblox.com/t/studio-beta-for-experience-controls-available-now/2567355)
- Live 15 Oct 2024:
  - The three-dot menu was replaced by a left-side hamburger menu next to the Roblox menu.
  - Controls are left-aligned, and creators cannot move or hide them. The right side is free for creators.
  - Icons are 44 px, chosen to meet WCAG 2.1 AAA target size.
  - Control width varies with the number of communication icons, and on portrait mobile it can span the full width.
  - Console and VR were excluded.
  - Roblox recommends TopbarSafeInsets/ScreenInsets and the TopbarInset signal so UI adapts automatically.
  — [Updated Experience Controls Now Live](https://devforum.roblox.com/t/updated-experience-controls-now-live/3215981)
- Community advice is to avoid hardcoded offsets: subtract `TopbarInset.Height` rather than checking magic heights such as `>37`. This is community advice, not official. — [Studio Beta thread](https://devforum.roblox.com/t/studio-beta-for-experience-controls-available-now/2567355)

**Console scaling**
- Treat it as a 10-foot UI (8–10 ft viewing distance):
  - Size everything in percentages and develop at low resolution first.
  - Use relative positions plus UISizeConstraint.
  - Detect large screens with `GuiService.ViewportDisplaySize` (`Enum.DisplaySize.Large` ≈ TVs).
  - Keep important elements inside the TV-safe zone. No numeric value is given.
  — [Console guidelines](https://create.roblox.com/docs/production/publishing/console-guidelines.md)
- `GuiService.IsTenFootInterface` always returns true on consoles, so don't use it to detect console players; use ViewportDisplaySize. — [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService.md)

### Inferences
- Rules for agents:
  - Root containers use Scale sizing with UIAspectRatioConstraint, or UISizeConstraint to cap them on PC and TV.
  - Text uses fixed TextSize plus AutomaticSize, or TextScaled plus UITextSizeConstraint(Min ≥ 9). See §7: TextScaled ignores the player's text-size setting, so prefer AutomaticSize.
  - Never put a size or aspect constraint on a child of a UIListLayout without expecting it to override the layout.
- Default every interactive ScreenGui to `ScreenInsets = CoreUISafeInsets` (the default), use `None` only for full-bleed backgrounds, and never compute top-bar space from constants.
- 44 px is Roblox's own touch target size, so use ≥ 44 px (AbsoluteSize) for touch targets. Check AbsoluteSize in Device Simulator at the smallest phone profile.

### Gaps
- No official numeric minimum touch target or minimum on-screen text px for mobile. The mobile-guidelines doc URL returned 404 and may have moved. The 44 px figure comes from the top-bar post only.
- I could not confirm `SafeAreaCompatibility` enum values, its default, or what it does from a fetched page. I also could not confirm whether `IgnoreGuiInset` is soft-deprecated in favour of ScreenInsets; the class page does not mark it deprecated.
- No numeric TV-safe-zone percentage in the console guidelines.

## 2. Input types: detection, switching, and CAS vs UIS vs the Input Action System (IAS)

### Takeaway
Detect the current input with `UserInputService.PreferredInput` (KeyboardAndMouse / Gamepad / Touch) and re-run layout on its change signal. Write new bindings with the Input Action System (fully released 11 Jun 2026). ContextActionService binding methods are now documented as "planned for deprecation". Default player scripts move to IAS on a phased schedule: opt-in now, default-on early 2027, legacy scripts removed mid 2027.

### Cited Findings
- `UserInputService.PreferredInput` is read-only and returns `Enum.PreferredInput` (`KeyboardAndMouse`=0, `Gamepad`=1, `Touch`=2). It updates with built-in devices and the most recent gamepad or KBM interaction. Recommended pattern: call the handler once, then connect `GetPropertyChangedSignal("PreferredInput")`. Example: a phone with a Bluetooth keyboard and mouse reports KeyboardAndMouse. — [Input overview](https://create.roblox.com/docs/en-us/input); [Scripting input](https://create.roblox.com/docs/scripting/input); [PreferredInput enum](https://robloxapi.github.io/ref/enum/PreferredInput.html)
- The gamepad doc names PreferredInput as the way to adapt UI. `GamepadEnabled` with `GamepadConnected` and `GamepadDisconnected` is the alternative. Studio has a Controller Emulator. — [Gamepad input](https://create.roblox.com/docs/input/gamepad.md)
- **ContextActionService:** the class page notice says its binding methods "aren't recommended for new work and are planned for deprecation. Use the Input Action System instead." With `createTouchButton`, CAS makes a "ContextActionGui" ScreenGui, with a maximum of 7 touch buttons. BindActionAtPriority defaults to priority 2000. — [ContextActionService](https://create.roblox.com/docs/reference/engine/classes/ContextActionService.md)
- **IAS timeline:**
  - Studio beta: May 2025. — [Studio Beta](https://devforum.roblox.com/t/studio-beta-new-input-action-system/3656214)
  - Client beta (publishable): around Aug 2025. — [Client Beta](https://devforum.roblox.com/t/client-beta-input-action-system-is-now-available-to-publish-in-experiences/3890979)
  - **Full release: 11 Jun 2026.** — [Full Release IAS](https://devforum.roblox.com/t/full-release-input-action-system-ias-newly-converted-player-scripts/4678416)
- **IAS instances:**
  - `InputContext` has `Enabled`, `Priority` and `Sink`. Sink consumes its KeyCodes from lower-priority contexts.
  - `InputAction` has `Type`: Bool, Direction1D, Direction2D, Direction3D or ViewportPosition. Its `Pressed` and `Released` events are Bool-only. `StateChanged` fires once while an analog value is held, so poll `GetState()` per frame for continuous input. Read-only `PreferredBinding` gives the binding that matches the current device.
  - `InputBinding` has `KeyCode`, `UIButton` (binds a GuiButton for touch), composite `Up/Down/Left/Right/Forward/Backward`, `PressedThreshold`/`ReleasedThreshold`, `Scale` (e.g. 0.01 for MouseDelta/TouchDelta), `PrimaryModifier`, and `DisplayName`/`DisplayImage`.
  - Give every action a gamepad, KBM and touch binding. Input Action Manager warns yellow for a missing binding and red for a duplicate.
  — [IAS docs](https://create.roblox.com/docs/input/input-action-system.md)
- Full-release additions:
  - Touch keycodes TouchPosition, TouchPinch and TouchDelta.
  - `UIModifier` on InputBinding.
  - `ClampMagnitudeToOne` (default true).
  - Gamepad navigation now routes button presses into IAS.
- PlayerScripts migration:
  - `Workspace.PlayerScriptsUseInputActionSystem`.
  - Phase 1 (now): default Disabled.
  - Phase 2 (early 2027 ETA): default Enabled.
  - Phase 3 (mid 2027 ETA): property removed and old scripts gone.
  - Code using PlayerModule internals such as `GetControls()` may break.
- Open issues from the thread: no UI-event support yet, and difficulty mapping four UI buttons to a Direction2D.
- The full-release post does not say CAS or UIS are deprecated.

  — [Full Release IAS](https://devforum.roblox.com/t/full-release-input-action-system-ias-newly-converted-player-scripts/4678416)
- Input Action Manager (table editor, Window > Input > Input Action Manager) is fully released. A third-party blog dates this to 29 Oct 2026; the official post's date is unconfirmed. — [Full Release IAM](https://devforum.roblox.com/t/full-release-input-action-manager/4965021/1); [gamineai blog](https://gamineai.com/blog/what-roblox-input-action-manager-full-release-changed-2026)

### Inferences
- Skill rule: one `InputContext` per UI mode (Gameplay, Menu, Modal) with priorities. When a modal opens, enable a high-priority Sink context that binds ButtonB/Escape to "Close". This replaces CAS BindActionAtPriority stacks.
- Keep `UserInputService` for raw queries such as PreferredInput, GetImageForKeyCode and mouse position. Don't write new code on CAS.
- Projects that fork PlayerModule must be audited before the early-2027 default flip.
- Prefer `PreferredInput` over `LastInputType` heuristics. LastInputType flips on every stray event, which causes UI flicker.

### Gaps
- No exact date found for when `PreferredInput` shipped. I also found no official statement on whether `LastInputType` or `TouchEnabled` checks are discouraged.

## 3. Gamepad/console navigation and console expectations

### Takeaway
Every interactive element must be reachable with D-pad/stick plus A (select) and B (back). Set GuiService.SelectedObject when a menu opens, use SelectionGroup + SelectionBehavior*=Stop to trap focus in modals, show device-correct button glyphs (InputActionLabel / GetImageForKeyCode), and disable the chat window on console.

### Cited Findings
- Console baseline:
  - Four directions, select and back must reach every UI element.
  - Roblox ships directional selection and a virtual cursor, but bespoke navigation is recommended for custom layouts.
  - Key actions should take few presses, so add shortcuts for essential actions.
  - Use progressive disclosure across screens rather than one packed screen.
  - Play audio on selection and traversal.
  - Use HapticEffect sparingly.
  - Disable the chat window on console.
  - Always provide content ratings.
  — [Console guidelines](https://create.roblox.com/docs/production/publishing/console-guidelines.md)
- Button icons: use `InputActionLabel` for IAS bindings. `UserInputService:GetImageForKeyCode()` returns default glyphs (ButtonA, ButtonX…), and `GetStringForKeyCode()` maps US key codes to the local layout. — [Console guidelines](https://create.roblox.com/docs/production/publishing/console-guidelines.md)
- InputActionLabel was a Studio beta, enabled via File > Beta Features, and not publishable when announced. — [IAS docs](https://create.roblox.com/docs/input/input-action-system.md); [InputActionLabel beta](https://devforum.roblox.com/t/studio-beta-no-code-hotkey-hints-with-inputactionlabel/4779420)
- Conventions: ButtonA accepts and ButtonB cancels. Thumbstick1 moves and Thumbstick2 drives the camera. L1, R1, X and Y are secondary actions. — [Gamepad input](https://create.roblox.com/docs/input/gamepad.md)
- GuiService members:
  - `SelectedObject` is the focused GuiObject and can reset to nil if the object goes off-screen.
  - `AutoSelectGuiEnabled`: the Select button or Backslash auto-selects.
  - `GuiNavigationEnabled` toggles default navigation.
  - `GuiService:Select(parent)` picks the visible selectable descendant with the lowest SelectionOrder.
  - `AddSelectionParent`/`AddSelectionTuple`/`RemoveSelectionGroup` are legacy group APIs and not marked deprecated.
  — [GuiService](https://create.roblox.com/docs/reference/engine/classes/GuiService.md)
- GuiObject members:
  - `Selectable`.
  - `NextSelectionUp/Down/Left/Right` (nil = engine picks).
  - `SelectionImageObject` overrides the highlight.
  - `SelectionOrder` (default 0, lower first).
  - `Interactable`: false makes GuiState NonInteractable.
  - `GuiState` (Idle/Press/NonInteractable…).
  - `Draggable` is deprecated in favour of UIDragDetector.
  — [GuiObject](https://create.roblox.com/docs/reference/engine/classes/GuiObject.md)
- GuiBase2d `SelectionGroup` (default false) enables `SelectionBehaviorUp/Down/Left/Right` (default `Escape`; `Stop` traps selection). `SelectionChanged(amISelected, prev, new)` bubbles to ancestors. — [GuiBase2d](https://create.roblox.com/docs/reference/engine/classes/GuiBase2d.md)

### Inferences
- Skill rules for modals and menus:
  - On open: when PreferredInput == Gamepad, set `GuiService.SelectedObject` to the default button.
  - Container: `SelectionGroup=true` with all four SelectionBehavior=Stop.
  - On close: restore the previous SelectedObject.
  - Bind B/Escape to close via a Sink InputContext.
- Set `Selectable=false` on decorative ImageButtons and labels inside lists. Give list and grid items explicit NextSelection* only when auto-navigation picks wrong.
- Add a custom `SelectionImageObject` that matches the theme, because the default highlight often clashes.

### Gaps
- No public Roblox console "certification" checklist beyond the console-guidelines page. Xbox and PlayStation TRCs are not public. I found no minimum console text size.

## 4. UI frameworks for Luau (React, Fusion, Vide, Roact)

### Takeaway
Roblox now publishes its React port officially on Wally as `roblox/react` + `roblox/react-roblox`: 17.3.14 published 9 Dec 2026, first Wally publish 30 Jun 2026, MIT. This supersedes the community `jsdotlua/react` mirror (17.2.1, Dec 2024, last pushed May 2025). Vide is the most actively released alternative (0.4.1, Jul 2026, MIT). Fusion 0.3 (Aug 2024) is stable but has had no release since, only occasional commits through Feb 2026. Legacy Roact is archived.

### Cited Findings (all checked via GitHub API and the Wally index, 10 Dec 2026)
| Library | Wally package | Latest | License | Maintenance |
|---|---|---|---|---|
| React Luau (Roblox official) | `roblox/react`, `roblox/react-roblox` (also `roblox/react-test-renderer`, `roblox/react-reconciler`) | 17.3.14 (Wally index commit 2026-12-09) | MIT | Roblox/react-lua last commit 2026-12-09; Wally versions 17.3.9→17.3.14 since 2026-06-30 |
| react-lua (community mirror) | `jsdotlua/react`, `jsdotlua/react-roblox` | 17.2.1 (GitHub release 2024-12-04) | MIT | last push 2025-05-23; effectively superseded |
| Fusion | `elttob/fusion` | 0.3.0 (GitHub tag v0.3-beta, 2024-08-30) | MIT | last commit 2026-02-02; no release since 0.3 |
| Vide | `centau/vide` | 0.4.1 (2026-07-11); 0.4.0 2026-01-17 | MIT | last push 2026-10-26 |
| Roact (legacy) | — | v1.4.4 (2022-08-16) | Apache-2.0 | **archived** (last push 2023-12-13) |

Sources: [Roblox/react-lua](https://github.com/Roblox/react-lua) · [Wally index](https://github.com/UpliftGames/wally-index) · [jsdotlua/react-lua](https://github.com/jsdotlua/react-lua) · [dphfox/Fusion](https://github.com/dphfox/Fusion) · [centau/vide](https://github.com/centau/vide) · [Roblox/roact](https://github.com/Roblox/roact)
- React Luau is "a comprehensive, but not exhaustive, translation of ReactJS 17.x into Luau". It adds Bindings, signal-like values that update without re-render and suit animations. Its docs include a Roact 1.x → Roact 17 migration guide. — [react-luau README](https://raw.githubusercontent.com/Roblox/react-luau/main/README.md); [react-luau.dev](https://react-luau.dev/)
- The jsdotlua org states its packages were originally MIT and remain MIT. — [jsdotlua org](https://github.com/jsdotlua)
- Vide is Solid-inspired, "fully Luau typecheckable", and declarative and reactive. Components are plain functions using `create "TextButton" {...}` and `source()`. — [Vide README](https://github.com/centau/vide)
- Fusion describes itself as a portable Luau reactive library with Roblox batteries included. — [Fusion README](https://github.com/dphfox/Fusion)

### Inferences (agent-oriented trade-offs)
- **Default for agent-written code: React Luau (`roblox/react`).**
  - Huge training-data overlap with ReactJS patterns (hooks, props, composition, keyed lists).
  - Official and actively maintained.
  - Has a test renderer and Jest integration (§8).
  - Pitfalls agents hit:
    - Luau React uses `React.createElement("Frame", props, children)`, or `e` aliasing, not JSX.
    - Event props use `[React.Event.Activated]` and `[React.Change.AbsoluteSize]`.
    - Refs use `ref = ...`.
    - Use Bindings, not state, for per-frame animation.
    - Children tables need unique string keys for stable reconciliation.
    - Pin one scope. Don't mix `jsdotlua/*` and `roblox/*` packages in one tree: they are duplicate React copies and hooks will break.
- **Vide:** smallest API and strongly typed, a good fit if the team wants fine-grained reactivity. Less training data, so agents will hallucinate Fusion or React idioms. The skill should include a cheat-sheet if chosen.
- **Fusion 0.3:** stable but stalled. Its API changed heavily between 0.2 and 0.3 (scopes), and agents often emit 0.2 syntax (`New`, `Computed(function() ... end)` without scope). Pin 0.3 and show 0.3 syntax if a project uses it.
- **Roact 1.x:** do not use for new work (archived). Existing Roact code should migrate to React Luau via the official guide.
- Pick exactly one framework per project and record it in the skill and project README. Parallel agents must not mix frameworks.

### Gaps
- No official Roblox DevForum announcement found for the official `roblox/react` and `roblox/jest` Wally publishing. Dates are inferred from Wally index commits.
- No benchmark data comparing React, Fusion and Vide performance was gathered.

## 5. Shared component set and theming

### Takeaway
Roblox now has native UI Styling (StyleSheet / StyleRule / StyleLink / StyleDerive, tokens as `$Token` attributes, themes via StyleDerive). It reached full release on 20 Jan 2026, StyleQuery was added in May 2026 and Styling Transitions in Jul 2026. Use it, or a single tokens module if using React, as the single source of colours, fonts, radii and spacing, so features built in parallel stay consistent.

### Cited Findings
- Model:
  - `StyleRule.Selector` matches a class (`"TextButton"`), a tag (`".ButtonPrimary"` via CollectionService), an instance name, a modifier pseudo-instance (`"::UICorner"`), a state (Enum.GuiState such as Hover) or a query (`@Name`).
  - `SetProperty` and `SetProperties` set values.
  - `StyleLink` (parented to a ScreenGui) applies one sheet to the whole tree. "Only one StyleSheet can apply to a given tree."
  - `StyleDerive` inherits tokens or rules.
  - Tokens are attributes referenced as `"$TokenName"` (UDim2, UDim, Color3, number, Enum.Font…).
  - Themes are sheets with identical token sets, switched by repointing StyleDerive.
  - Styled properties show ⚠ in Properties, and instance overrides show bold.
  — [UI Styling docs](https://create.roblox.com/docs/ui/styling.md)
- Full release on 20 Jan 2026, with the no-code Style Editor in the Studio UI tab. Known limitations: you can't style multiple pseudo-instances of the same type (e.g. two UIStrokes; workaround is unique names or tags), and nested pseudo-instances were not yet supported. — [Full Release UI Styling](https://devforum.roblox.com/t/full-release-ui-styling-is-officially-released/4275082)
- StyleQuery (11 May 2026) adds conditional styling by screen size, input type or accessibility settings. Styling Transitions add TweenInfo-based transitions (post updated 27 Jul 2026). — [StyleQuery release](https://devforum.roblox.com/t/full-release-stylequery-more-styling-features/4566519); [Styling Transitions](https://devforum.roblox.com/t/full-release-styling-transitions/4646870); [UI Styling docs](https://create.roblox.com/docs/ui/styling.md)

### Inferences
- Skill rule: one `Theme` source. Either a token StyleSheet (instance-based UI) or a typed `Theme.luau` tokens module (React/Vide).
- Components never hardcode Color3, Font or TextSize. The minimum shared kit is Button (Primary/Secondary/Danger), IconButton, Panel/Card, Modal (focus trap + close binding), Toast/Notification queue, List/Grid with keyed items, and a Tooltip/InputHint (glyph via PreferredBinding). Each takes `LayoutOrder` and `Size` from its parent and never positions itself absolutely.
- StyleQuery can carry device-specific tweaks (gamepad focus ring, larger touch sizes) declaratively instead of branching in code.
- Whether native Styling and React-set props conflict is unverified (gap). Safest: for React UIs, keep styling in props from a tokens module, or apply Styling only via tags and never set the same property from props.

### Gaps
- Docs don't state specificity/priority rules or how runtime script writes interact with styled properties. No performance notes on Styling were found.

## 6. New UI primitives 2024–2026 and performance costs

### Takeaway
Use UIListLayout flex (UIFlexItem) for responsive rows and columns. The UIStroke upgrades (scaled thickness, inner/outer border, offset, multiple strokes) are out of beta. CanvasGroup costs texture memory and re-renders on resize. Draggable is replaced by UIDragDetector.

### Cited Findings
- UIListLayout Flex features:
  - Wrapping, grow and shrink, space distribution, and per-line alignment.
  - Per-item overrides through `UIFlexItem` (e.g. `FlexMode = Fill` for spacers).
  - Client release was live on all devices except Quest VR.
  — [Flex client release](https://devforum.roblox.com/t/flex-features-for-uilistlayout-client-release/3096190); [UIFlexItem](https://create.roblox.com/docs/reference/engine/classes/UIFlexItem)
- UIStroke improvements:
  - Studio beta in Sep 2025, later "[Full Release] UIStroke Improvements" (exact date unconfirmed).
  - New properties: `StrokeSizingMode` (FixedSize px / ScaledSize relative to parent; font-size relative on text), `BorderStrokePosition` (Center/Inner/Outer), `BorderOffset` (UDim), `ApplyStrokeMode` (Contextual/Border), and `ZIndex` among multiple strokes (equal ZIndex = undefined order).
  - `LineJoinMode` defaults to Round.
  - Tweening `Thickness` on text renders many glyph sizes each frame, causing performance problems and flicker.
  — [UIStroke](https://create.roblox.com/docs/reference/engine/classes/UIStroke.md); [UIStroke improvements thread](https://devforum.roblox.com/t/studio-beta-uistroke-improvements-scaling-offsets-and-more/3958036); [Weekly recap Sep 22–26 2025](https://devforum.roblox.com/t/weekly-recap-september-22-26-2025/3961633)
- CanvasGroup:
  - Uses extra texture memory, capped by the client's QualityLevel. Exceeding the cap renders a **blank** group.
  - Resizing forces a new texture, so keep sizes static.
  - Flattening needs `ZIndexBehavior = Sibling`.
  - Always clips descendants.
  - `GroupTransparency` and `GroupColor3` are its main reasons to exist.
  — [CanvasGroup](https://create.roblox.com/docs/reference/engine/classes/CanvasGroup.md)
- Clipping does not work on rotated containers or ones with UICorner, and docs suggest CanvasGroup for those cases. — [Frames](https://create.roblox.com/docs/ui/frames.md)
- `GuiObject.Draggable` is deprecated in favour of `UIDragDetector`. — [GuiObject](https://create.roblox.com/docs/reference/engine/classes/GuiObject.md)

### Inferences
- Use CanvasGroup only for short-lived whole-panel fades, tints or rounded clipping, never as a default wrapper or around lists that resize. Prefer tweening individual transparencies, or UIScale for pop-in effects.
- Replace manual stroke-scaling scripts with `StrokeSizingMode = ScaledSize`.
- Use flex (`HorizontalFlex`/`VerticalFlex`, UIFlexItem) before writing custom layout code.

### Gaps
- Not researched this pass, so verify before the skill cites specifics: 9-slice (`ScaleType.Slice`, `SliceCenter`, `SliceScale`), Path2D, rich-text tag list, and exact UIStroke full-release date.
- No quantitative per-instance costs (draw calls, memory) were found for UIGradient, UIStroke or CanvasGroup.

## 7. Accessibility and localisation

### Takeaway
Respect three player settings: `GuiService.PreferredTextSize`, `PreferredTransparency` and `ReducedMotionEnabled`. TextScaled text ignores PreferredTextSize, so use AutomaticSize with fixed TextSize for body text. Never use colour alone; pair it with icons or text. Mark text `AutoLocalize` and leave room for expansion. Automatic translation covers 18 languages but not images with baked text, platform pass or badge names, or player-owned item names.

### Cited Findings
- **PreferredTextSize:** default Medium, with Large, Larger and Largest options. AutomaticSize elements grow with it, TextWrapped text re-wraps, and `TextService:GetTextSize()` and `GetTextBoundsAsync()` honour it. **TextScaled text is not scaled by it**, and UITextSizeConstraint clamps it regardless. — [Accessibility guidelines](https://create.roblox.com/docs/production/publishing/accessibility.md)
- **PreferredTransparency:** 1 = default, 0 = opaque. Multiply each BackgroundTransparency by it, tag affected elements, and listen to its change signal. — [Accessibility guidelines](https://create.roblox.com/docs/production/publishing/accessibility.md)
- **ReducedMotionEnabled:** when true, set TweenInfo time to 0 or use fades (e.g. CanvasGroup GroupTransparency) instead of motion. — [Accessibility guidelines](https://create.roblox.com/docs/production/publishing/accessibility.md); [Accessibility settings announcement](https://devforum.roblox.com/t/introducing-accessibility-settings/2723187)
- Over 5% of people have some colour blindness, so pair colour with symbols. Don't convey events by sound alone, and give separate SFX, music and speech volume controls. The page gives no numeric contrast ratio. — [Accessibility guidelines](https://create.roblox.com/docs/production/publishing/accessibility.md)
- Localisation:
  - Automatic Text Capture only captures objects with `AutoLocalize` enabled. For a TextBox it captures only PlaceholderText.
  - Strings take days to reach the Translator Portal from live play, or 1–2 min from Studio capture.
  - Automatic translation fills only blank entries and doesn't override manual ones. Lock entries to protect them.
  - Not captured: default leaderboard and chat, player-owned items and tools, images with embedded text, and platform badge and pass names.
  - 18 languages, with per-character quotas.
  — [Automatic translations](https://create.roblox.com/docs/production/localization/automatic-translations.md)
- `RootLocalizationTable` needs AutoLocalize true on the object and its ancestors and falls back to parent tables. `GuiBase2d.Localize` is deprecated. — [GuiBase2d](https://create.roblox.com/docs/reference/engine/classes/GuiBase2d.md)
- TopbarSafeInsets UI may scale to the whole screen while translation feedback is open (bug report). — [DevForum bug](https://devforum.roblox.com/t/using-topbarsafeinsets-makes-it-very-inconvenient-to-give-translation-feedback/4032185)

### Inferences
- Skill rules:
  - Body and button text use fixed `TextSize` from tokens, `AutomaticSize`, `TextWrapped`, and a UIListLayout parent, so text can grow for PreferredTextSize and translation.
  - Reserve TextScaled for big display numbers only.
  - Never bake text into images.
  - Set `AutoLocalize=false` on dynamic numbers and player names.
  - Build dynamic strings with a Translator (`LocalizationService:GetTranslatorForPlayerAsync` + `FormatByKey`). This is unverified this pass; check the localisation scripting doc.
- Rarity colours: use a colour-blind-safe set *and* a second channel (icon shape, border pattern or rarity name text). The commonly cited Okabe-Ito palette is an outside convention, not a Roblox source.

### Gaps
- No Roblox-sourced contrast ratio, minimum text size (beyond MinTextSize ≥ 9), or colour-blind palette. I did not fetch the localisation scripting page (Translator API) or official text-expansion guidance.

## 8. Testing UI (Jest, React test tools, human checks)

### Takeaway
Roblox now publishes Jest Roblox on Wally (`roblox/jest`, `roblox/jest-globals` 3.21.0, Nov 2026; first Wally publish Aug 2026, MIT), alongside `roblox/react-test-renderer`. React Testing Library Lua exists (MIT, ports RTL v12.1.5, updated Sep 2026) but is distributed via Rotriever, not the `roblox` Wally scope; the community `jsdotlua/react-testing-library` is only at 12.2.1-rc.1 (2024). Automate logic, props→tree and interaction tests; keep layout, safe-area, readability and feel as human or Device Simulator checks.

### Cited Findings
- Jest packages:
  - `Roblox/jest-roblox` is MIT, with its last commit on 2026-12-08 ("Publish to LPM").
  - Its README installs from Wally as dev-dependencies and publishes 34 modules under `roblox/*`.
  - The Wally index has `roblox/jest` 3.20.0 → 3.21.0, first published 2026-08-03.
  - The community `jsdotlua/jest` is 3.10.0 (2024-12-23).
  — [Roblox/jest-roblox](https://github.com/Roblox/jest-roblox); [Wally index](https://github.com/UpliftGames/wally-index); [jsdotlua/jest-lua](https://github.com/jsdotlua/jest-lua)
- The Wally `roblox` scope also contains `react-test-renderer`, `react-reconciler`, `roact-compat`, `signals` and `testez`. It does **not** contain react-testing-library or dom-testing-library. — [Wally index roblox scope](https://github.com/UpliftGames/wally-index/tree/main/roblox)
- React Testing Library Lua:
  - Port of RTL v12.1.5 that requires Jest Roblox ≥ 3.0.
  - Installs via Rotriever (`github.com/roblox/react-testing-library-lua.git@12.1.5`).
  - Queries by text, placeholder or test id, "the way a user would".
  - MIT, last push 2026-09-02.
  — [Roblox/react-testing-library-lua](https://github.com/Roblox/react-testing-library-lua)
- The existing skill already points to Studio testing APIs (virtual input simulation, multi-client control) and Device/Network Simulator for viewport and input. — [Studio testing APIs](https://devforum.roblox.com/t/new-studio-testing-apis-and-assistant-improvements/4657854); [Device simulator full release](https://devforum.roblox.com/t/full-release-new-device-simulator-toolbar-and-network-simulator/4861695/1)
- Gamepad testing without hardware: Studio Controller Emulator. — [Gamepad input](https://create.roblox.com/docs/input/gamepad.md)

### Inferences
- Automate with Jest in a Roblox runtime:
  - Pure view-model and logic modules (formatters, sorting, eligibility to show a button).
  - Component render tests with react-test-renderer (tree shape, Text, Visible) and RTL-style interaction (find by text, fire Activated, assert callback or state).
  - Theme-token usage lint (grep for `Color3.fromRGB` outside the Theme module).
- Report progress per the user's global rule.
- Keep as human checks:
  - Overlap with top bar, notches and default touch controls at the smallest phone, a tablet portrait/landscape and a 1080p TV profile in Device Simulator.
  - Readability at 10 ft.
  - Gamepad reachability of every element and focus trapping in modals.
  - Largest PreferredTextSize, plus a long-language (e.g. German) pass.
  - Feel and animation, and real-device memory for CanvasGroup-heavy screens.
- Jest UI tests need the Roblox engine (Studio, or a cloud runner), not plain Lune. Lune can only test pure-Luau modules that don't touch Instances.

### Gaps
- I didn't verify a headless runner for Jest UI tests in this pass (e.g. Open Cloud Luau Execution vs run-in-roblox). That likely overlaps another researcher's testing scope.
- No official guidance found on snapshot testing UI trees, or on whether RTL Lua works with the `roblox/react` 17.3.x Wally packages.
