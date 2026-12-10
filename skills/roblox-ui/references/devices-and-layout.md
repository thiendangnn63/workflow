# Devices and layout

- Check the smallest supported phone, a wider phone or tablet, a desktop window, and a TV-sized viewport for gamepad. Include both orientations if the game supports rotation. Compare the player's default graphics and UI settings as needed and check safe areas at the smallest viewport.
- Lay out interactive UI within `CoreUISafeInsets`. For a full-bleed visual, place the non-interactive art in a separate layer. A GUI intended to share the top bar can use `TopbarSafeInsets` for the area the controls leave available. Read the dynamic `TopbarInset` for custom placement there. [ScreenInsets](https://create.roblox.com/docs/reference/engine/enums/ScreenInsets)
- Use layout, padding and constraints to prevent clipped rows, then allow content to scroll when a panel reaches its available height. Verify bottom controls remain usable beside the default touch controls. Check the BOBLO 44 px touch target against the button's actual `AbsoluteSize`.
- Respawn twice. Confirm each persistent GUI and its listeners are present once, and temporary overlays reset or close as designed. [On-screen containers](https://create.roblox.com/docs/ui/on-screen-containers)
