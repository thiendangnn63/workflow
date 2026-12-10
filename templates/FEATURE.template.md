# F_: <Feature name>

Written by the orchestrator (Claude Code) before the split. Agents build to this file.

## Acceptance criteria
Copied from the GDD. Every one must be covered by a test or a `[human]` checklist line.

- [ ] When ..., then ...

## Interface contract
The orchestrator writes the shared files below on `feature/Fn` before branching, so both agents start from them.

### Modules
| Module path | Public functions (signature) | Owner |
|-------------|------------------------------|-------|
| `src/...` | `Name.fn(arg: Type): Return` | claude / codex |

### Remotes
| Name | Direction | Payload | Server validation |
|------|-----------|---------|-------------------|
| | client→server / server→client | `{ field: Type }` | types, ranges, rate limit |

### Data schema changes
| Field | Type | Default | Migration from previous version |
|-------|------|---------|---------------------------------|
| | | | |

### Shared files written by the orchestrator
-

## Task split

### Claude Code
- Task:
- Why this agent (from `ROUTING.md`):
- Owns (may create or edit): `src/...`, `tests/...`

### Codex
- Task:
- Why this agent (from `ROUTING.md`):
- Owns (may create or edit): `src/...`, `tests/...`

Rule: no file is owned by both. If a task needs a file the other agent owns, the split is wrong; re-split.

## Branches
- Integration: `feature/Fn` (from `main`)
- `feature/Fn-claude`, `feature/Fn-codex` (from `feature/Fn`, one worktree each)

## Done when
- [ ] Both handoffs written
- [ ] Merged into `feature/Fn`, `merge.md` written
- [ ] Review clean (max 3 rounds, then blocker in `STATE.md`)
- [ ] `lune run check` green on `feature/Fn`
- [ ] Merged to `main`, tagged `Fn-done`, `STATE.md` updated
- [ ] New human-testable behaviors added to `TEST_CHECKLIST.md`
