---
name: roblox-visual-modelling
description: Build, revise, and review Roblox props, buildings, modular kits, and environment details with visual references and repeatable previews. Use for shape, player-relative scale, materials, modular assembly, or feedback about a particular face of a model.
---

# Roblox visual modelling

Use the project's `roblox-development` guidance to resolve the Studio instance, worktree, and authoritative edit source. Work in the feature's owned model or an isolated review place. Use the GDD's art direction and the feature's placement and gameplay requirements.

Keep Studio interaction inside Roblox Studio MCP. Leave desktop input and window focus to the user. When a Studio operation is unavailable through MCP, work from the authorized model file or an offline preview and record the remaining Studio check.

1. **Start from something visible.** Open an approved in-engine asset, screenshot, or concept image. Identify what to carry over in the silhouette, proportions, palette, and trim. Put the desired footprint, front direction, and points the player needs to reach in the asset brief. Use the game's avatar or actual gameplay camera as the scale reference. During pre-development, stage the prop at its intended use height with a measured floor, counter, or doorway and record those dimensions.
2. **Block out the largest forms in the target scene.** Check what the player sees from the approach before spending time on detail. Match generic props to the approved kit first. When third-party reuse fits the brief, search Creator Store via MCP for props that match the palette, scale, and detail level. Inspect imports in an isolated Edit scene, select the geometry needed, and record the creator, listing, asset ID, and terms. Use editable Roblox parts or a generator for architectural forms and modular variants. Use a mesh where the silhouette or deformation warrants one. Keep the editable source in the assigned worktree and preserve the project's placement pivot, attachments, and collision contract.
3. **Give the agent visual evidence.** Capture a three-quarter view, the opposite side when it can be seen, and the normal player approach. In Studio MCP, use `screen_capture` with an explicit camera position and look-at target. Record the lighting, camera and revision so the next capture matches. For a scale revision, keep the same avatar or nearby fixture and camera framing. Inspect repeated details around the model. For layered props, inspect their contact with the base or surface from the opposite side during blockout.
4. **Revise a named issue and recapture.** Say what appears in which view, then change the source and rerun the same views. Check the exact export or synced model in the destination place for scale, lighting, placement, collision, and gameplay clearance. In furnished rooms, inspect floor seams at player height and check adjacent furniture footprints together in plan. Verify clearances around stools with seating, table overhangs, and circulation all present. For a modular kit, place enough adjacent pieces to show seams and corners under normal play.
5. **Hand off the evidence.** Link the editable source and verified build. Record the filename and revision used for each capture and playtest, and identify any offline renders. If the export changes after a check, rerun the affected check or identify the earlier export it covered. Record the part count when evaluating repeated placement and measure expected scene density before setting a production budget. Keep any human sign-off in the existing project checklist.

Append one Decisions log row in `.workflow/STATE.md` for each decision or change worth remembering, with the date, who, skill name, what changed, why, and files touched. Skip formatting and routine reruns.

## Approved examples

Open the standalone model to inspect its groups and geometry. Use the accompanying captures to see how it reads in context.

- [Harbor Supply](references/harbor-supply.md) for player-relative scale, consistent detail across faces, and a ground pivot.
- [Shoyu Ramen](references/shoyu-ramen.md) for countertop scale, layered details, and a Studio capture fallback.
- [Low Tide Ramen](references/low-tide-ramen.md) for a furnished restaurant with seating clearance, floor transitions, and storefront wayfinding.

For reusable references, export the model as `.rbxmx` or `.rbxm` and include one or two informative captures. Keep a review place when the lesson depends on the surrounding layout, lighting, camera, or gameplay.

## Building checks

- Check wayfinding from the actual player route after installing awnings, blinds, and other trim. For a projecting sign, check both sidewalk directions at player height. Wait for text to render, then inspect the words in the capture.
- Keep one tile grid and walk height across connected rooms. Place material changes at deliberate thresholds. Pair the player-height seam review with measurements of the exported tile footprints, joint widths, and walk heights at thresholds.
- Walk past seats in both directions with a representative avatar and record any unintended seating. Approach from the intended direction, sit, stand, and confirm the seat is available again. A static clearance check can miss incidental limb contact with a seat.
- For static Creator Store props, inspect the imported descendants for scripts, package links, and stray cameras. Keep the geometry and appearance dependencies needed for the scene. Reopen the export and verify that meshes and textures render in the furnished scene.

## Studio capture fallback

If a framed capture is blank, position the camera in the isolated Studio review scene using `CameraType.Scriptable`, `CFrame.lookAt`, and `Camera.Focus`. Let the viewport redraw, then call `screen_capture` again without the per-call camera override. Preserve the returned image when the client exposes the image bytes. Use an offline render for the remaining angles if captures stay unreliable, and label each image by its source.

## Offline preview

When Studio capture is unavailable, run the [offline renderer](scripts/render-preview.mjs) with Node.js and Lune. It reads opaque blocks, balls, cylinders, and asset-free sphere meshes on block Parts with unit scale and zero offset. It writes front and rear three-quarter views and a low approach view, and prints approximate bounds in studs.

```text
node scripts/render-preview.mjs "path/to/prop.rbxmx" "path/to/review-output" +Z
```

Run from the skill directory or use absolute paths. Pass the model's front axis as `+Z`, `-Z`, `+X`, or `-X`. An optional fourth argument selects a Lune executable when it is outside PATH. Append `--overhead` for tabletop arrangements, floor plans, or layered props. Open the PNGs as images. These renders auto-fit the model and use their own lighting. Use the printed dimensions for numeric scale checks and finish the in-context review in Studio. Review imported meshes, textures, translucency, rigs, and emitters in Studio.
