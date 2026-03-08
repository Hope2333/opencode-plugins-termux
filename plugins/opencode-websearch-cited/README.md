# opencode-websearch-cited package workspace

Per-plugin packaging workspace for `ghoulr/opencode-websearch-cited`.

Layout:

- `repo/` - cloned upstream source
- `scripts/` - fetch/build/stage/package helpers
- `packaging/` - dpkg-deb + makepkg templates
- `debug/staged/` - staged tree copied from builder
- `debug/*.deb`, `debug/*.pkg.tar.*` - latest local packaging outputs
- `packing/` - per-plugin packaging outputs
