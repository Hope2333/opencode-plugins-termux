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

## Termux bin wrappers

For plugins that ship a meaningful CLI surface, package-manager installs should expose
the command in **Termux's** bin directory:

- `$(PREFIX)/bin/...`
- practically: `/data/data/com.termux/files/usr/bin/...`

Do **not** mimic generic Linux `/usr/bin` paths directly.

Important rules:

- Only generate a `$PREFIX/bin` wrapper after the packaged CLI is proven runnable in the
  packaged layout.
- Do not blindly reuse npm global-install wrappers when they depend on npm-specific
  semantics (optional platform packages, postinstall linking, external node_modules layout).
- Prefer one of these strategies:
  1. bundle the CLI into a self-contained runtime artifact, or
  2. ship the required production dependency tree with the package.

Special handling:

- `oh-my-opencode` uses the package name `oh-my-opencode` instead of `opencode-plugin-omo`
  and installs a Termux wrapper at `$PREFIX/bin/oh-my-opencode`.

## Adaptive upstream patching

`oh-my-opencode` currently needs a Termux-specific build-time patch layer.

That patching is now applied through an adaptive patcher instead of full-file shell rewrites:

- known upstream target paths are checked first
- per-file patch operations use targeted replacements on known anchors
- build logs emit `patch:<name>=applied|fallback-applied:<path>` summary lines

This reduces maintenance risk, but the patcher is still **path-sensitive** if upstream doctor
or plugin internals are heavily refactored.

## Doctor expectations on Termux

After the current hardening pass, `oh-my-opencode doctor` on Termux should treat these as
real environment prerequisites rather than packaging bugs:

- no LSP servers installed
- `gh` installed but not authenticated

And these should no longer be treated as packaging regressions on Termux:

- missing OpenCode binary when `opencode` exists under `$PREFIX/bin`
- custom provider overrides declared in `opencode.json`
- `comment-checker` being unavailable on Termux (unsupported upstream platform)

## Current recommended oauth candidates

- `gustavodiasdev/opencode-qwencode-auth`
- `foxswat/opencode-qwen-auth`
- `andyvandaric/opencode-ag-auth` (active alternative)
