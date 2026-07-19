# Uninstalling OpenCode Documentation Mirror

## Quick Uninstall

From anywhere, run:
```bash
~/.opencode-docs/uninstall.sh
```

Or use the docs command:
```bash
/oc-docs uninstall
```

## What Gets Removed

The uninstaller will remove:

1. **The /oc-docs command** from `~/.config/opencode/commands/oc-docs.md`
2. **The opencode-docs skill** from `~/.config/opencode/skills/opencode-docs/`
3. **The installation directory**: `~/.opencode-docs`

## Manual Uninstall

If you prefer to uninstall manually:

### 1. Remove the command file and skill:
```bash
rm -f ~/.config/opencode/commands/oc-docs.md
rm -rf ~/.config/opencode/skills/opencode-docs
```

### 2. Remove the installation directory:
```bash
rm -rf ~/.opencode-docs
```

## Multiple Installations

If you have multiple installations (e.g., from testing different versions), the uninstaller will notify you about other locations it finds. You'll need to remove each one separately.

To find all installations:
```bash
find ~ -name "opencode-docs" -type d 2>/dev/null | grep -v ".opencode-docs"
```

## Complete Removal

After uninstalling, there should be no traces left except any custom files you added to the installation directory.

## Reinstalling

To reinstall after uninstalling:
```bash
curl -fsSL https://codeberg.org/zcutlip/opencode-docs/raw/branch/main/install.sh | bash
```
