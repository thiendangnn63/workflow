# Test checklist: <Game name>

Tags:
- `[auto]`: ticked only when the named test passes in `lune run check`
- `[human]`: ticked only by the human. Agents never tick these.
- `[auto→human]`: a script exists but needs a human to run or judge it (e.g. multi-client)

Deferred items: replace `[ ]` with `[~]` and add `deferred: <reason>`.

Bugs found by the human: add a `[human]` line under the feature saying what went wrong. An agent turns it into a failing automated test first, then fixes it.

## Every build
- [ ] [auto] `stylua --check` passes
- [ ] [auto] `selene` passes
- [ ] [auto] Lune unit tests pass
- [ ] [auto] Engine (Jest-Lua) tests pass
- [ ] [auto] Every remote rejects wrong types, out-of-range values and high call rates

## Data
- [ ] [auto] New player gets the default data
- [ ] [auto] Data saves and loads round-trip
- [ ] [auto] Migration from every earlier schema version works
- [ ] [auto] Session lock: the same player joining a second server doesn't overwrite data
- [ ] [human] Leave mid-action and rejoin: nothing lost or duplicated

## Devices
- [ ] [human] Phone, portrait and landscape
- [ ] [human] Tablet
- [ ] [human] PC, keyboard and mouse
- [ ] [human] Controller

## Multiplayer
- [ ] [human] 2+ real clients see the same state
- [ ] [auto→human] Behavior under high ping and packet loss

## F1: <name>
- [ ] [auto] ...
- [ ] [human] ...

## F2: <name>

## F3: <name>

## F4: <name>

## F5: <name>

## F6: <name>

## Sign-off
- [ ] [human] Gate 3: everything ticked or deferred with a reason (date)
