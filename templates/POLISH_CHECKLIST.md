# Polish checklist: <Game name>

Fixed list plus anything raised during testing (add under "From testing"). Work is split with `ROUTING.md` and goes through the same branch, handoff and merge loop as development, in smaller tasks.

## Game feel
- [ ] Every player action has feedback: sound, tween or particle
- [ ] Camera behaves well in tight spaces and on all devices
- [ ] Input feels instant; anything waiting on the server shows a pending state

## UI
- [ ] All UI uses the shared UI kit; spacing, colors and fonts consistent
- [ ] Scales on phone, tablet, PC and console; nothing off-screen or overlapping
- [ ] Touch targets big enough on phone
- [ ] Loading screen while data loads
- [ ] Error messages tell the player what to do next

## Onboarding
- [ ] A new player learns the core loop in the first 60 seconds without walls of text
- [ ] Tested with someone who has never seen the game [human]

## Audio
- [ ] Music and SFX volumes balanced
- [ ] Mute or volume setting works and is saved

## Performance
- [ ] MicroProfiler pass on a low-end phone profile; no spikes during normal play
- [ ] Memory under the GDD budget
- [ ] No per-frame allocations or heavy loops in hot paths
- [ ] Streaming settings checked for map size

## Robustness
- [ ] Rejoin mid-action works
- [ ] Server shutdown saves all player data (`BindToClose`)
- [ ] Playable under lag and packet loss

## Accessibility
- [ ] Text readable at default size on phone
- [ ] Nothing relies on color alone (colorblind-safe)
- [ ] Nothing relies on sound alone

## Content
- [ ] No typos, placeholder text or placeholder art
- [ ] Every asset listed in `Workflow/assets/ASSETS.md` or the game's asset list, with source and license
- [ ] Reusable assets and modules copied back to `Workflow/assets/` with catalog entries

## From testing
- [ ]

## Sign-off
- [ ] [human] Gate 4: a full session played, nothing blocks release (date)
