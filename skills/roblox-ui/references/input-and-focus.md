# Input and modal focus

Use a single owner for the overlay stack and derive enabled contexts and focus from the top overlay. Keep a reference to the invoking control on each push.

1. On open, render and mount the controls, put focus on a selectable default after mount, and activate the overlay's input context. Reapply gamepad focus if `PreferredInput` switches to Gamepad while the overlay is open. For a scrolling list, scroll the selected row into view and check selection after filtering or removing rows.
2. While a blocking modal is open, disable the covered interactions and keep selection inside the active `SelectionGroup`. A higher-priority `InputContext` with `Sink` suppresses conflicting bindings in lower-priority contexts. Test the actual open and close key through press and release, including legacy gameplay listeners and underlying menus.
3. On close, restore focus to the invoking control only if it is still mounted, visible through its ancestors, eligible for selection and within the newly active view. Otherwise select that view's default or clear selection. Clear stale overlays and contexts when the UI owner is torn down or respawn resets the view.

Use a single close action for Escape, ButtonB and the visible close control. Confirm one dismissal per input and that closing a nested modal leaves the parent active. [Input Action System](https://create.roblox.com/docs/input/input-action-system), [InputContext](https://create.roblox.com/docs/reference/engine/classes/InputContext), [GuiBase2d](https://create.roblox.com/docs/reference/engine/classes/GuiBase2d)
