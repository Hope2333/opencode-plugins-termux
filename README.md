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
make all PLUGIN=opencode-qwen-auth MODE=source
make all PLUGIN=example MODE=source
```

## Per-plugin subdirectories (build/debug)

Each plugin has its own independent packaging subproject under `plugins/`:

- `plugins/oh-my-opencode/`
- `plugins/opencode-qwencode-auth/`
- `plugins/opencode-qwen-auth/`
- `plugins/example/` (template)

Router behavior:

- top-level Makefile only delegates into each plugin subproject
- each plugin subproject owns fetch/build/stage/package steps

Legacy note:

- `tools/plugin-builder.sh` remains for reference, but the router flow is now preferred.

Artifacts:

- `plugins/<name>/packing/deb/*.deb`
- `plugins/<name>/packing/pacman/*.pkg.tar.*`

Subproject temp/work dirs are ephemeral by default:

- `<plugin>/ .work/`
- `<plugin>/packing/`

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
