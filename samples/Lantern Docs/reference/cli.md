# CLI reference

| Command | What it does |
|---------|--------------|
| `lantern new <name>` | Creates a new site |
| `lantern build` | Builds the site into `./site` |
| `lantern serve` | Builds, serves and rebuilds on change |
| `lantern search <query>` | Searches the index from the terminal |
| `lantern doctor` | Checks your setup |

## Global flags

- `--config <path>` uses another configuration file.
- `--quiet` prints only errors.
- `--verbose` prints every step.

## Exit codes

| Code | Meaning |
|-----:|---------|
| 0 | Success |
| 1 | Build failed |
| 2 | Invalid configuration |
