# Builder workflow

1. `make fetch PLUGIN=<key>`
2. `make build PLUGIN=<key>`
3. `make stage PLUGIN=<key> MODE=source`
4. `make deb PLUGIN=<key>`
5. `make pacman PLUGIN=<key>`

`make all` runs all steps for the selected plugin.

Output policy (per plugin):

- default root: `plugins/<name>/packing`
- with `ODIR=/path`: output redirected under `ODIR`
- with `MIX=1`: artifacts flattened in one folder
