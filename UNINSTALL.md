# Uninstalling OpenCode Documentation Mirror

## Quick Uninstall

### For v0.3+ (installed at ~/.opencode-docs)

From anywhere, run:
```bash
~/.opencode-docs/uninstall.sh
```

Or use the docs command:
```bash
/docs uninstall
```

### For v0.2 or older (custom installation locations)

Navigate to your installation directory and run:
```bash
./uninstall.sh
```

## What Gets Removed

The uninstaller will remove:

1. **The /docs command** from `~/.opencode/commands/docs.md`
2. **The auto-update hook** from `~/.opencode/settings.json`
3. **The installation directory**:
   - v0.3+: `~/.opencode-docs`
   - v0.2 or older: wherever you installed it

## Manual Uninstall

If you prefer to uninstall manually:

### 1. Remove the command file:
```bash
rm -f ~/.opencode/commands/docs.md
```

### 2. Remove the hook from OpenCode settings:
Use /hooks in OpenCode CLI or Edit `~/.opencode/settings.json` direction to remove the PreToolUse hook that references opencode-docs.

### 3. Remove the installation directory:

For v0.3+:
```bash
rm -rf ~/.opencode-docs
```

For older versions:
```bash
rm -rf /path/to/your/opencode-docs
```

## Multiple Installations

If you have multiple installations (e.g., from testing different versions), the uninstaller will notify you about other locations it finds. You'll need to remove each one separately.

To find all installations:
```bash
find ~ -name "opencode-docs" -type d 2>/dev/null | grep -v ".opencode-docs"
```

## Backup Created

The uninstaller may create a backup of your OpenCode settings at `~/.opencode/settings.json.backup` before removing hooks, just in case.

## Complete Removal

After uninstalling, there should be no traces left except:
- The backup file `~/.opencode/settings.json.backup` (if hooks were removed)
- Any custom files you added to the installation directory

## Reinstalling

To reinstall after uninstalling:
```bash
curl -fsSL https://codeberg.org/zcutlip/opencode-docs/raw/branch/main/install.sh | bash
```
