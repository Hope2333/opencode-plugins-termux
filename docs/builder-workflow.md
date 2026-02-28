# Builder workflow

1. `make fetch PLUGIN=<key>`
2. `make stage PLUGIN=<key> MODE=source`
3. `make deb PLUGIN=<key>`
4. `make pacman PLUGIN=<key>`

`make all` runs all steps.

Output policy:

- default root: `./packing`
- with `ODIR=/path`: output redirected under `ODIR`
- with `MIX=1`: artifacts flattened in one folder
