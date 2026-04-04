# OpenCode Documentation Mirror

[![Last Update](https://img.shields.io/gitea/last-commit/zcutlip/opencode-docs/main?gitea_url=https://codeberg.org&label=docs%20updated)](https://codeberg.org/zcutlip/opencode-docs/commits/branch/main)
[![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Linux-blue)]()

Local mirror of OpenCode documentation from https://opencode.ai/docs, updated every 3 hours.

## Why This Exists

- **Faster access** - Reads from local files instead of fetching from web
- **Automatic updates** - Attempts to stay current with the latest documentation
- **Track changes** - See what changed in docs over time
- **Better OpenCode integration** - Allows OpenCode to explore documentation more effectively

## Prerequisites

- **git** - For cloning and updating the repository
- **jq** - For JSON processing in the auto-update hook
- **curl** - For downloading the installation script
- **OpenCode** - Obviously :)

## Installation

```bash
curl -fsSL https://codeberg.org/zcutlip/opencode-docs/raw/branch/main/install.sh | bash
```

This will:
1. Install to `~/.opencode-docs`
2. Create the `/docs` slash command
3. Set up a PreToolUse hook for automatic updates

## Usage

### Read documentation
```bash
/docs config          # Read config documentation
/docs providers       # Read providers documentation
/docs mcp-servers     # Read MCP servers documentation
```

### Check freshness
```bash
/docs -t              # Show sync status with GitHub
/docs -t config       # Check sync status, then read config docs
```

### See what's new
```bash
/docs what's new      # Show recent documentation changes
```

### Uninstall
```bash
/docs uninstall       # Get command to remove opencode-docs
```

### Customize command name
Rename the command file to change the slash command:
```bash
mv ~/.opencode/commands/docs.md ~/.opencode/commands/oc.md
# Now use /oc instead of /docs
```

## Available Topics

The mirror covers all OpenCode documentation including:
- **Getting started**: Install, configure, initialize
- **Usage**: Go, TUI, CLI, Web, IDE, Zen, Share, GitHub, GitLab
- **Configuration**: Tools, Rules, Agents, Models, Themes, Keybinds, Commands, Formatters, Permissions, LSP, MCP servers, ACP, Skills, Custom Tools
- **Advanced**: SDK, Server, Plugins, Ecosystem
- **Platform**: Network, Enterprise, Troubleshooting, Windows/WSL

Run `/docs` to see the full list of available topics.

## How Updates Work

- GitHub Actions fetches the latest docs every 3 hours
- When you use `/docs`, it checks for updates from GitHub
- Updates are pulled automatically when available
- Run `/docs -t` to manually check sync status

To force an update, re-run the installer:
```bash
curl -fsSL https://codeberg.org/zcutlip/opencode-docs/raw/branch/main/install.sh | bash
```

## Local Development

For iterating on the installer, helper script, or command file:

```bash
# Populate docs (if not already done)
python scripts/fetch_opencode_docs.py

# Install in development mode (symlinks, auto-update hook no-ops)
./install.sh --development
```

Development mode:
- Creates a symlink from `~/.opencode-docs` to your current directory
- Changes to your local repo are immediately reflected
- The auto-update hook is installed but becomes a no-op (won't `git pull`)
- Everything else works identically to a normal installation

To switch back to a normal installation, run the installer without `--development`.

## Uninstalling

```bash
/docs uninstall
# or
~/.opencode-docs/uninstall.sh
```

See [UNINSTALL.md](UNINSTALL.md) for manual uninstall instructions.

## Security Notes

- The installer modifies `~/.opencode/settings.json` to add an auto-update hook
- The hook only runs `git pull` when reading documentation files
- All operations are limited to the documentation directory
- No data is sent externally - everything is local

## Contributing

Contributions are welcome!

- **Bug Reports**: [Open an issue](https://codeberg.org/zcutlip/opencode-docs/issues)
- **Feature Requests**: [Start a discussion](https://codeberg.org/zcutlip/opencode-docs/issues)
- **Documentation**: Help improve docs or add examples

## License

Documentation content belongs to Anomaly (the OpenCode team).
This mirror tool is open source - contributions welcome!
