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
cd ~/.local/share/chezmoi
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

Edit the shared instructions in `dot_claude/CLAUDE.md`. Codex reads those instructions through `~/.codex/AGENTS.md`. The instructions reference shared rules, skills, and the `agentsay.sh` comment helper under `~/.agents`. Chezmoi also renders the coding standards into Claude’s rules directory so Claude can load them by file type. The comment helper uses `cowsay`.

Use `~/.agents/locks/heavy.lock` for heavy commands. It points to the original lock file so existing sessions and new sessions still queue on the same lock.

Set the shared reasoning effort in `.chezmoidata/agent-defaults.toml`. The `modify_` templates update selected settings, add the Rex startup hooks, and preserve unrelated settings such as models, permissions, and desktop state. Use `chezmoi diff` before `chezmoi apply`. For settings managed by a template, edit the template from the source repo.

Work machines can add `~/.config/agent-work/claude-settings.json`. It is a JSON object containing just the local settings to merge, such as work plugin and marketplace definitions. Keep this file outside the dotfiles repo and set its mode to `600`. An optional `~/.config/agent-work/linear-workspace` holds the workspace slug for Claude’s statusline links. Work-only skills can stay under `~/.claude/skills`. The comment skill can also use a local `example-comments.md` in its skill directory.

A private work repo is useful if the overlay needs a backup or a second work machine. Check it out to `~/.config/agent-work` on the work machine. The same templates load it from that location. Link any skill folders in that checkout into `~/.claude/skills` or `~/.agents/skills` on the work machine. Keep credentials and session state in the apps that own them.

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
