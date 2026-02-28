# opencode-plugins-termux

External plugin builder/packager for OpenCode on Termux.

This project packages plugins separately from core `opencode-termux` to improve resilience and rollback control.

## Scope

- Termux first-class support (dpkg + pacman style outputs)
- GNU/Linux secondary compatibility path (builder scripts remain POSIX shell + python)
- Initial plugins:
  - `omo` (`code-yeongyu/oh-my-opencode`)
  - `qwen-oauth-gd` (`gustavodiasdev/opencode-qwencode-auth`)
  - `qwen-oauth-fox` (`foxswat/opencode-qwen-auth`)

## Build examples

```bash
make list
make all PLUGIN=omo MODE=source
make all PLUGIN=qwen-oauth-gd MODE=source
```

## Per-plugin subdirectories (build/debug)

Each plugin has its own workspace under `plugins/`:

- `plugins/oh-my-opencode/`
- `plugins/opencode-qwencode-auth/`
- `plugins/opencode-qwen-auth/`

Builder behavior:

- clones upstream into `<plugin-dir>/repo/`
- stages snapshot into `<plugin-dir>/debug/staged/`
- copies latest built artifacts into `<plugin-dir>/debug/`

Artifacts:

- `packing/deb/*.deb`
- `packing/pacman/*.pkg.tar.*`

Builder temp/work dirs are ephemeral by default:

- `.work/`
- `staging/`

Set `KEEP_STAGING=1` only for debugging sessions.

## Plugin policy (Termux)

Default recommendation is **file-plugin mode** in `~/.config/opencode/opencode.json`.

Example:

```json
{
  "$schema": "https://opencode.ai/config.json",
  "plugin": [
    "file:///data/data/com.termux/files/home/.config/opencode/local-plugins/ag-auth"
  ]
}
```

Reason: avoids fragile named-plugin auto-install chains when npm/bun postinstall/native deps drift.
