#!/bin/bash
set -euo pipefail
# OpenCode Docs Installer
# This script installs opencode-docs to ~/.opencode-docs
# Version is synced from version.txt by scripts/stamp-version.sh

VERSION="0.4.0"

echo "OpenCode Docs Installer v$VERSION"
echo "==============================="

# Fixed installation location
INSTALL_DIR="$HOME/.opencode-docs"

# Branch to use for installation
INSTALL_BRANCH="main"

# Parse flags
DEV_MODE=false
for arg in "$@"; do
    case "$arg" in
        --development) DEV_MODE=true ;;
        --help|-h)
            echo "OpenCode Docs Installer v$VERSION"
            echo ""
            echo "Installs the OpenCode documentation mirror to ~/.opencode-docs."
            echo ""
            echo "What gets installed:"
            echo "  - Offline documentation mirror in ~/.opencode-docs"
            echo "  - /oc-docs slash command (~/.config/opencode/commands/oc-docs.md)"
            echo "  - opencode-docs skill (~/.config/opencode/skills/opencode-docs/)"
            echo "  - Helper script for on-demand documentation updates"
            echo ""
            echo "Flags:"
            echo "  --development    Symlink current directory as ~/.opencode-docs (for contributors)"
            echo "  --help, -h       Show this help message"
            echo ""
            echo "Usage:"
            echo "  curl -fsSL https://codeberg.org/zcutlip/opencode-docs/raw/branch/main/install.sh | bash"
            echo "  ./install.sh --development        # Local development mode"
            echo "  ./install.sh --help               # Show this help"
            exit 0
            ;;
    esac
done

# Check dependencies
echo "Checking dependencies..."
for cmd in git jq curl; do
    if ! command -v "$cmd" &> /dev/null; then
        echo "❌ Error: $cmd is required but not installed"
        echo "Please install $cmd and try again"
        exit 1
    fi
done
echo "✓ All dependencies satisfied"


# Function to safely update git repository
safe_git_update() {
    local repo_dir="$1"
    cd "$repo_dir"

    # Get current branch
    local current_branch
	current_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown")

    # Determine which branch to use - always use installer's target branch
    local target_branch="$INSTALL_BRANCH"

    # If we're on a different branch or have conflicts, we need to switch
    if [[ "$current_branch" != "$target_branch" ]]; then
        echo "  Switching from $current_branch to $target_branch branch..."
    else
        echo "  Updating $target_branch branch..."
    fi

    # Set git config for pull strategy if not set
    if ! git config pull.rebase >/dev/null 2>&1; then
        git config pull.rebase false
    fi

    echo "Updating to latest version..."

    # Try regular pull first (use target branch)
    if git pull --quiet origin "$target_branch" 2>/dev/null; then
        return 0
    fi

    # If pull failed, try more aggressive approach
    echo "  Standard update failed, trying harder..."

    # Fetch latest
    if ! git fetch origin "$target_branch" 2>/dev/null; then
        echo "  ⚠️  Could not fetch from GitHub (offline?)"
        return 1
    fi

    # If we're switching branches, skip the change detection - just force clean
    if [[ "$current_branch" != "$target_branch" ]]; then
        echo "  Branch switch detected, forcing clean state..."
        local needs_user_confirmation=false
    else
        # Check what kind of changes we have (only when staying on same branch)
        local has_conflicts=false
        local has_local_changes=false
        local has_untracked=false
        local needs_user_confirmation=false

        # Check for merge conflicts (but ignore conflicts on docs_manifest.json - that's expected)
        local non_manifest_conflicts
		non_manifest_conflicts=$(git status --porcelain | grep "^UU\|^AA\|^DD" | grep -v "docs/docs_manifest.json" 2>/dev/null)
        if [[ -n "$non_manifest_conflicts" ]]; then
            has_conflicts=true
            needs_user_confirmation=true
        fi

        # Check for uncommitted changes (but ignore docs_manifest.json - that's expected)
        local non_manifest_changes
		non_manifest_changes=$(git status --porcelain | grep -v "docs/docs_manifest.json" 2>/dev/null)
        if [[ -n "$non_manifest_changes" ]]; then
            has_local_changes=true
            needs_user_confirmation=true
        fi

        # Check for untracked files (but ignore common temp files)
        if git status --porcelain | grep "^??" | grep -v -E "\.(tmp|log|swp)$" | grep -q . 2>/dev/null; then
            has_untracked=true
            needs_user_confirmation=true
        fi
    fi

    # If we have significant changes, ask user for confirmation
    if [[ "$needs_user_confirmation" == "true" ]]; then
        echo ""
        echo "⚠️  WARNING: Local changes detected in your installation:"
        if [[ "$has_conflicts" == "true" ]]; then
            echo "  • Merge conflicts need resolution"
        fi
        if [[ "$has_local_changes" == "true" ]]; then
            echo "  • Modified files (other than docs_manifest.json)"
        fi
        if [[ "$has_untracked" == "true" ]]; then
            echo "  • Untracked files"
        fi
        echo ""
        echo "The installer will reset to a clean state, discarding these changes."
        echo "Note: Changes to docs_manifest.json are handled automatically."
        echo ""
        read -p "Continue and discard local changes? [y/N]: " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            echo "Installation cancelled. Your local changes are preserved."
            echo "To proceed later, either:"
            echo "  1. Manually resolve the issues, or"
            echo "  2. Run the installer again and choose 'y' to discard changes"
            return 1
        fi
        echo "  Proceeding with clean installation..."
    else
        # If only manifest changes/conflicts (or no changes), proceed silently
        local manifest_only_changes
		manifest_only_changes=$(git status --porcelain | grep "docs/docs_manifest.json" 2>/dev/null)
        if [[ -n "$manifest_only_changes" ]]; then
            local conflict_type
			conflict_type=$(echo "$manifest_only_changes" | grep "^UU")
            if [[ -n "$conflict_type" ]]; then
                echo "  Resolving manifest file conflicts automatically..."
            else
                echo "  Handling manifest file updates automatically..."
            fi
        fi
    fi

    # Force clean state - handle any conflicts, merges, or messy states
    if [[ "$needs_user_confirmation" == "true" ]]; then
        echo "  Forcing clean update (discarding local changes)..."
    else
        echo "  Updating to clean state..."
    fi

    # Abort any in-progress merge/rebase
    git merge --abort >/dev/null 2>&1 || true
    git rebase --abort >/dev/null 2>&1 || true

    # Clear any stale index
    git reset >/dev/null 2>&1 || true

    # Force checkout target branch (handles detached HEAD, wrong branch, etc.)
    git checkout -B "$target_branch" "origin/$target_branch" >/dev/null 2>&1

    # Reset to clean state (discards all local changes - user confirmed if needed)
    git reset --hard "origin/$target_branch" >/dev/null 2>&1

    # Clean any untracked files that might interfere
    git clean -fd >/dev/null 2>&1 || true

    echo "  ✓ Updated successfully to clean state"

    return 0
}

# Main installation logic
echo ""

# Handle development mode
if [[ "$DEV_MODE" == "true" ]]; then
    echo ""
    echo "🔧 Development mode detected"
    echo "  Linking $(pwd) → ~/.opencode-docs"

    # Remove existing installation (directory or symlink)
    if [[ -e "$INSTALL_DIR" || -L "$INSTALL_DIR" ]]; then
        rm -rf "$INSTALL_DIR"
        echo "  Removed existing installation"
    fi

    # Create symlink
    ln -s "$(pwd)" "$INSTALL_DIR"
    echo "✓ Development symlink created"

    # Auto-populate docs if empty
    if [[ ! -f "$INSTALL_DIR/docs/docs_manifest.json" ]]; then
        echo ""
        echo "No docs found, running fetcher..."
        python3 "$INSTALL_DIR/scripts/fetch_opencode_docs.py" || {
            echo "⚠️  Fetcher failed — you'll need to run it manually later"
            echo "  python3 scripts/fetch_opencode_docs.py"
        }
    fi

    cd "$INSTALL_DIR"
else
    # Check if already installed at new location
    if [[ -d "$INSTALL_DIR" && -f "$INSTALL_DIR/docs/docs_manifest.json" ]]; then
        echo "✓ Found installation at ~/.opencode-docs"
        echo "  Updating to latest version..."

        # Update it safely
        safe_git_update "$INSTALL_DIR"
        cd "$INSTALL_DIR"
    else
        # Fresh installation
        echo "No existing installation found"
        echo "Installing fresh to ~/.opencode-docs..."

        git clone -b "$INSTALL_BRANCH" https://codeberg.org/zcutlip/opencode-docs.git "$INSTALL_DIR"
        cd "$INSTALL_DIR"
    fi
fi

# Now we're in $INSTALL_DIR, set up the new script-based system
echo ""
echo "Setting up OpenCode Docs v$VERSION..."

# Copy helper script from template
echo "Installing helper script..."
if [[ -f "$INSTALL_DIR/scripts/opencode-docs-helper.sh" ]]; then
    cp "$INSTALL_DIR/scripts/opencode-docs-helper.sh" "$INSTALL_DIR/opencode-docs-helper.sh"
    chmod +x "$INSTALL_DIR/opencode-docs-helper.sh"
    echo "✓ Helper script installed"
else
    echo "  ⚠️  Template file missing, attempting recovery..."
    # Try to fetch just the template file
    if curl -fsSL "https://codeberg.org/zcutlip/opencode-docs/raw/branch/$INSTALL_BRANCH/scripts/opencode-docs-helper.sh" -o "$INSTALL_DIR/opencode-docs-helper.sh" 2>/dev/null; then
        chmod +x "$INSTALL_DIR/opencode-docs-helper.sh"
        echo "  ✓ Helper script downloaded directly"
    else
        echo "  ❌ Failed to install helper script"
        echo "  Please check your installation and try again"
        exit 1
    fi
fi

# Always update command (in case it points to old location)
echo "Setting up /oc-docs command..."
mkdir -p ~/.config/opencode/commands

# Handle upgrade from old /docs command
if [[ -f ~/.config/opencode/commands/docs.md ]]; then
    if grep -q "opencode-docs-helper.sh" ~/.config/opencode/commands/docs.md 2>/dev/null; then
        mv ~/.config/opencode/commands/docs.md ~/.config/opencode/commands/docs.md.disabled
        echo "  Disabled old /docs command → docs.md.disabled (rename back to re-enable)"
    else
        echo "  Found existing /docs command (not ours) — leaving in place"
    fi
fi

# Create simplified docs command
cat > ~/.config/opencode/commands/oc-docs.md << 'EOF'
Execute the OpenCode Docs helper script at ~/.opencode-docs/opencode-docs-helper.sh

Usage:
- /oc-docs - List all available documentation topics
- /oc-docs <topic> - Read specific documentation with link to official docs
- /oc-docs -t - Check sync status without reading a doc
- /oc-docs -t <topic> - Check freshness then read documentation
- /oc-docs whats new - Show recent documentation changes (or "what's new")

Examples of expected output:

When reading a doc:
📚 COMMUNITY MIRROR: https://codeberg.org/zcutlip/opencode-docs
📖 OFFICIAL DOCS: https://opencode.ai/docs

[Doc content here...]

📖 Official page: https://opencode.ai/docs/hooks

When showing what's new:
📚 Recent documentation updates:

• 5 hours ago:
  📎 https://codeberg.org/zcutlip/opencode-docs/commit/eacd8e1
  📄 data-usage: https://opencode.ai/docs/data-usage
     ➕ Added: Privacy safeguards
  📄 security: https://opencode.ai/docs/security
     ✨ Data flow and dependencies section moved here

📎 Full changelog: https://codeberg.org/zcutlip/opencode-docs/commits/branch/main/docs
📚 COMMUNITY MIRROR - NOT AFFILIATED WITH OPENCODE

Every request checks for the latest documentation from GitHub (takes ~0.4s).
The helper script handles all functionality including on-demand updates.

Execute: ~/.opencode-docs/opencode-docs-helper.sh $ARGUMENTS
EOF

echo "✓ Created /oc-docs command"

# Install skill
echo "Installing opencode-docs skill..."
if [[ -f "$INSTALL_DIR/skills/opencode-docs/SKILL.md" ]]; then
    mkdir -p ~/.config/opencode/skills/opencode-docs
    cp "$INSTALL_DIR/skills/opencode-docs/SKILL.md" ~/.config/opencode/skills/opencode-docs/SKILL.md
    echo "✓ Installed opencode-docs skill"
else
    echo "  ⚠️  Skill template missing, skipping skill install"
fi

# Note: Do NOT modify docs_manifest.json - it's tracked by git and would break updates

# Success message
echo ""
echo "✅ OpenCode Docs v$VERSION installed successfully!"
echo ""
echo "📚 Command: /oc-docs (user)"
echo "🧠 Skill: opencode-docs"

if [[ "$DEV_MODE" == "true" ]]; then
    echo "🔧 Development mode: linked to $(pwd)"
    echo "📂 Location: ~/.opencode-docs (symlink)"
    echo ""
    echo "Usage examples:"
    echo "  /oc-docs config          # Read config documentation"
    echo "  /oc-docs -t             # Check when docs were last updated"
    echo "  /oc-docs what's new    # See recent documentation changes"
else
    echo "📂 Location: ~/.opencode-docs"
    echo ""
    echo "Usage examples:"
    echo "  /oc-docs config          # Read config documentation"
    echo "  /oc-docs -t             # Check when docs were last updated"
    echo "  /oc-docs what's new    # See recent documentation changes"
fi

echo ""
echo "Official documentation:"
for f in "$INSTALL_DIR/docs"/*.md; do
	[ -f "$f" ] && basename "$f" .md;
done | sort | column -c 60

echo ""
echo "Additional topics:"
for f in "$INSTALL_DIR/docs/errata"/*.md; do
	[ -f "$f" ] || continue
	name=$(basename "$f" .md)
	[ ! -f "$INSTALL_DIR/docs/$name.md" ] && echo "$name"
done | sort | column -c 60
