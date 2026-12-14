# dotfiles

Dotfiles managed with [chezmoi](https://www.chezmoi.io/) for macOS, Linux, and NixOS.

## Quick Start

### New Machine

1. Run the bootstrap script for your system:

```bash
# macOS — installs Homebrew, packages, casks, chezmoi
./bootstrap/darwin.sh

# NixOS — checks chezmoi is in configuration.nix
./bootstrap/nixos.sh

# Other Linux — installs chezmoi
./bootstrap/linux.sh
```

2. Initialize and apply:

```bash
chezmoi init --apply -s ~/dotfiles git@github.com:ec965/dotfiles.git
```

### Existing Machine

```bash
chezmoi update
```

## Day-to-Day Workflow

Edit files in place, then pull changes back into the source:

```bash
# Re-add all changed files
chezmoi re-add

# Or a single file
chezmoi re-add ~/.config/nvim/init.lua

# Commit from the source directory
cd "$(chezmoi source-path)"
git add -A && git commit
```

Or edit from the source side:

```bash
chezmoi edit ~/.config/nvim/init.lua
chezmoi apply
```

Add a new file:

```bash
chezmoi add ~/.config/foo/bar.toml
```

## Claude Code and Codex

Claude reads `~/.claude/CLAUDE.md`. Codex reads the same file through `~/.codex/AGENTS.md`. The shared file has separate orchestration rules for Fable in Claude and Astra in Codex.

### Edit and apply

Edit the source files in `~/dotfiles`.

| To change | Edit |
| --- | --- |
| Shared instructions or orchestration rules | [`dot_claude/CLAUDE.md`](dot_claude/CLAUDE.md) |
| Coding standards | [`dot_agents/rules/coding-standards.md`](dot_agents/rules/coding-standards.md). Chezmoi also renders this into Claude’s path-scoped rules directory. |
| Shared reasoning effort | [`.chezmoidata/agent-defaults.toml`](.chezmoidata/agent-defaults.toml) |
| App settings | [`dot_claude/modify_settings.json`](dot_claude/modify_settings.json) or [`dot_codex/modify_private_config.toml`](dot_codex/modify_private_config.toml). These update selected keys and preserve your app-local settings. |
| Rex startup hook for both apps | [`.chezmoitemplates/agent-rex-session-start`](.chezmoitemplates/agent-rex-session-start) |

The shared skills and `agentsay.sh` are reachable under `~/.agents`. `agentsay.sh` uses `cowsay`. Both assistants use `~/.agents/locks/heavy.lock`, which points to the original lock so sessions using either path share one queue.

Preview and apply just the assistant files.

```bash
chezmoi diff ~/.agents ~/.claude ~/.codex
chezmoi apply ~/.agents ~/.claude ~/.codex
```

### Work machines

Put work plugin and marketplace settings in `~/.config/agent-work/claude-settings.json` with file mode `600`. Chezmoi merges that JSON into Claude’s settings when the file exists. The optional `linear-workspace` file in the same directory sets the workspace slug for Claude’s statusline links. Work-only skills and comment examples can live in the app’s skill directory.

For a backup or another work machine, you can check out a private repo at `~/.config/agent-work`. The templates already read that location. Link any work skills into `~/.claude/skills` or `~/.agents/skills` and keep credentials and session state in the apps.

## Structure

```
dotfiles/
├── .chezmoi.toml.tmpl         # Auto-detected OS data (darwin/nixos/linux)
├── .chezmoiexternal.toml      # External git repos (antidote)
├── .chezmoiignore             # OS-conditional file exclusion
├── .chezmoiscripts/           # Run scripts (chsh, mise install, etc.)
├── bootstrap/                 # Per-system bootstrap scripts
│   ├── darwin.sh
│   ├── linux.sh
│   └── nixos.sh
├── dot_gitconfig
├── dot_zshenv
├── dot_config/
│   ├── zsh/                   # Zsh config (ZDOTDIR)
│   ├── tmux/
│   ├── rex/                   # Rex keybindings
│   ├── nvim/
│   ├── ghostty/
│   ├── Code/User/             # VSCode settings
│   └── mise/
├── dot_agents/                # Shared rules, skills, scripts, and assets
├── dot_claude/                # Shared instructions and Claude Code config
└── dot_codex/                 # Codex config and link to the shared instructions
```

## OS Behavior

|                         | macOS            | Linux | NixOS |
| ----------------------- | ---------------- | ----- | ----- |
| git, zsh, tmux, nvim    | yes              | yes   | yes   |
| ghostty, vscode, claude, codex | yes       | yes   | no    |
| mise                    | yes              | yes   | no    |
| brew packages/casks     | bootstrap script | —     | —     |
| chsh                    | run script       | —     | —     |

On NixOS, only base configs are deployed. Tools and desktop apps should be managed through `configuration.nix`.

## Run Scripts

| Script         | Trigger            | What it does                      |
| -------------- | ------------------ | --------------------------------- |
| `setup-shell`  | Once               | `chsh -s /bin/zsh` on macOS       |
| `mise-install` | On config change   | Runs `mise install`               |
| `vscode-mac`   | On settings change | Copies VSCode files to macOS path |

## License

MIT
