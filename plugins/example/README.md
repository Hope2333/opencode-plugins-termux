# example plugin workspace

This is a packaging template for new plugins.

Layout:

- `repo/` - minimal local plugin source (template)
- `scripts/` - fetch/build/stage/package helpers
- `packaging/` - dpkg-deb + makepkg templates
- `debug/` - build outputs (generated)

Use `make all` to exercise the full flow.
