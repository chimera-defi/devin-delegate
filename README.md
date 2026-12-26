# devin-delegate

> **Retired 2026-12-16.** We no longer use or maintain this; it stays here for reference.

`scripts/devin-delegate` wraps `devin -p` and accepts `--task`, `--workspace` and `--check`. Set `DEVIN_DELEGATE_TIMEOUT` to change the default 600-second timeout.

From the checkout root, test with a fake Devin CLI and install the wrapper.

```bash
bash tests/e2e.sh
install -Dm755 scripts/devin-delegate "$HOME/.local/bin/devin-delegate"
```

For live use, put `~/.local/bin`, the Devin CLI and GNU `timeout` on `PATH`. Run `devin-delegate --help` for usage. The optional shell shim is not included in this repository.

Removed 2026-11-08 (zero use in 30 days): fallback engines, telemetry, history, envelope, cache, batch, dashboard, safety sandbox, manage CLI, MCP server, scheduled workflows.
