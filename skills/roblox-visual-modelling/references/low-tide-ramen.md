# Low Tide Ramen

A fresh session used the skill to build a furnished restaurant with a dining room, order counter, kitchen, restroom, and delivery entrance. The user accepted the revised restaurant after identifying a remaining storefront sign issue. The reference includes that sign fix.

[Import the editable restaurant model into Roblox Studio](models/Low%20Tide%20Ramen.rbxm)

![Studio Edit view of the dining room and counter before the sign fix](low-tide-ramen-dining.jpg)

![Offline west sidewalk view of the final restaurant with the RAMEN sign above the awning](low-tide-ramen-sidewalk.png)

- **Check the floor as a continuous surface.** The connected rooms share a 3-stud grid and one flush collision surface. The checker measured a 0.065-stud minimum joint across the 330 tiles. Materials change at thresholds.
- **Check circulation with seats active.** The revised booth and counter stool have a 2.935-stud gap. An R15 forearm still triggered a seat after a clearance sweep passed. The seven counter stools and four seats in the nearest booth now use a **Sit** prompt. Studio tested walking both ways, sitting, jumping up, and the prompt returning before the sign revision.
- **Review signage after fitting the storefront trim.** The original blinds obscured the projecting sign. Raising it and moving it forward cleared the highest canopy detail by 0.27 studs. Both sidewalk directions were checked in offline renders of the final export.

The standalone model contains 1,801 anchored parts, 220 colliders, 29 seats, and 23 lights. Lune reopened the sign-fixed export and checked it against the matching review place.

## Creator Store props

The imported props contain zero scripts and no package links. Mesh and texture dependencies remain in the export. The model's authored seating script is separate from the imports.

- Fire Extinguisher Prop by s1ix6 Productions. [Creator Store listing](https://create.roblox.com/store/asset/15287388443)
- Wall Clock by EdwardDane. [Creator Store listing](https://create.roblox.com/store/asset/14017166278)

Both free listings were used in Roblox Studio under the [Creator Store Terms](https://en.help.roblox.com/hc/en-us/articles/21308223046932-Creator-Store-Terms).
