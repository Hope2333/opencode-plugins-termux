# Example plugin template

`plugins/example` is a minimal, buildable packaging template.

Use it to validate the latest per-plugin packaging standard and to guide new plugin ports.

Key points:

- `repo/` contains a minimal local plugin entry.
- `scripts/` mirrors the fetch/build/stage/package pipeline.
- `packaging/` includes dpkg-deb and makepkg templates.
- `make all` runs the full flow for the example plugin.
