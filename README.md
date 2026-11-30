# firstmate-copilot

A fork of [kunchenguid/firstmate](https://github.com/kunchenguid/firstmate) with **GitHub Copilot CLI (`copilot`)** support ready to run out of the box on macOS and Linux.

## What Is Different from Upstream

This fork merges the GitHub Copilot CLI harness adapter from upstream [PR #8588](https://github.com/kunchenguid/firstmate/pull/8588) onto `main` and adds fixes for open review items and real-world macOS usage:

- **Full GitHub Copilot CLI adapter**: Supports Copilot as a primary Firstmate session, crewmate/scout worker, and persistent secondmate on `tmux` and classic `herdr` (0.9.x), with tracked primary hooks (`.github/hooks/firstmate-primary.json`), per-task worker plugins (`bin/fm-copilot-plugin.sh`), and background typed-wake supervision (`bin/fm-copilot-wake.sh`).
- **No copied login secrets**: Per-task `state/<id>.copilot-home/config.json` carries only non-secret account identity pointers (`loggedInUsers`, `lastLoggedInUser`) so OS keyring login (macOS Keychain / Linux libsecret) works without copying `authTokens` or `copilotTokens` to disk. Keyring-less hosts can pass `COPILOT_GITHUB_TOKEN` or `GH_TOKEN` in the environment.
- **Fleet-safe tmux naming and `FM_HOME` isolation**: `bin/fm-copilot-primary.sh` scopes tmux session names to both checkout root and effective `FM_HOME`, pins `FM_HOME` into tmux sessions, and prevents stale inherited `FM_HOME` values from redirecting launches or hooks to another fleet.
- **Hardened composer draft protection**: Copilot composer parsing (`bin/fm-composer-lib.sh`) normalizes Unicode whitespace, checks rule widths and tmux cursor alignment, and preserves block-box characters so wakes do not submit into existing drafts.
- **macOS & npm-installed Copilot CLI 1.0.117 support**: Recognizes npm-installed Copilot (`node .../bin/copilot`, `@github/copilot/*`) in process liveness, harness detection, session lock ancestry, and wake monitoring; allows Copilot's built-in `task_complete` and `stop_agent` tools in the delegation guard; fixes macOS Bash 3.2 and BSD test portability; and verifies Copilot CLI `1.0.105`–`1.0.117`.

## First-Time Setup & Usage

Firstmate has no separate app install — the cloned repository is the distro.

### Requirements

- [GitHub Copilot CLI](https://github.com/github/copilot-cli) (`copilot`), signed in via `/login` (OS keyring) or `COPILOT_GITHUB_TOKEN` / `GH_TOKEN`
- `git`, `jq`, and the GitHub CLI (`gh auth login`)
- `tmux` (default) or classic `herdr` (0.9.x, protocol >= 14) — required because Copilot lacks native async hook rewake, so Firstmate wakes idle sessions through a multiplexer pane
- `treehouse` (for isolated worker worktrees) and `tasks-axi` (for the durable backlog)

### Clone and Configure

```sh
git clone https://github.com/yoodan/firstmate-copilot
cd firstmate-copilot

# Install worktree and backlog tools (if not already installed)
bin/fm-install-treehouse.sh ~/.local/bin
npm install -g tasks-axi

# Pin Copilot as the worker harness and select tmux or herdr
mkdir -p config
printf 'copilot\n' > config/crew-harness
printf 'tmux\n' > config/backend   # or 'herdr' if running inside classic herdr 0.9.x
```

> **Note for Herdr App (`hc`) users**: Copilot workers are currently enabled only on `tmux` and classic `herdr`. Keep `config/backend` set to `tmux`; running the launcher inside a Herdr App tab opens a `tmux` session inside that tab automatically.

### Launch Firstmate

```sh
cd firstmate-copilot
bin/fm-copilot-primary.sh --allow-all
```

1. On first launch, approve the Copilot folder-trust prompt for `firstmate-copilot` so `.github/hooks/firstmate-primary.json` loads.
2. Firstmate runs `bin/fm-session-start.sh` automatically and greets you.
3. Start giving tasks in chat, for example:
   - `"Add my project github.com/<you>/<repo> as local-only"` (keeps all changes local until you approve) or `"as direct-PR"` (workers open PRs and wait for your merge approval).
   - `"Scout <repo> and explain how auth works"` (read-only investigation worker).
   - `"In <repo>, fix the failing test"` (spawns an isolated Copilot worker in a new `tmux` window or `herdr` tab).

## Core Firstmate Documentation

For everything about how Firstmate works — architecture, project delivery modes (`no-mistakes`, `direct-PR`, `local-only`, `+yolo`), built-in skills (`/bearings`, `/ahoy`, `/afk`, `/quiet`, `/stow`), secondmates, and other harnesses/backends — see the parent repository:

- **[kunchenguid/firstmate README](https://github.com/kunchenguid/firstmate#readme)**

Key local references in this fork:

- [docs/supervision-protocols/copilot.md](docs/supervision-protocols/copilot.md) — Copilot typed-wake supervision protocol
- [docs/configuration.md](docs/configuration.md) — operational home layout, `FM_HOME`, harness and backend config
- [docs/tmux-backend.md](docs/tmux-backend.md) / [docs/herdr-backend.md](docs/herdr-backend.md) — supported backends for Copilot
- [docs/documentation-audiences.md](docs/documentation-audiences.md) — documentation placement rules
- [AGENTS.md](AGENTS.md) — supervisor contract loaded by the primary session
