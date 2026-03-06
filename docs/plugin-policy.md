# Plugin policy (Termux-first)

## Named plugin chain

Named plugin entries (`"plugin": ["name"]`) are supported, but may fail on Termux due to:

- network instability during fetch
- npm/bun postinstall behavior drift
- native dependency/platform constraints

## File plugin mode

Recommended default for Termux:

- clone/build plugin externally
- register via `file://` path in `opencode.json`

This mode is more deterministic and easier to rollback.

## Version fallback

If a plugin's `package.json` version is invalid, the build falls back to the latest
GitHub release tag (git tags) from the plugin repository.

## Current recommended oauth candidates

- `gustavodiasdev/opencode-qwencode-auth`
- `foxswat/opencode-qwen-auth`
- `andyvandaric/opencode-ag-auth` (active alternative)
