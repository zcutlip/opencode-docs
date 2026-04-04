#!/bin/bash
set -euo pipefail

# OpenCode Docs Installer v0.4.0
# This script installs/migrates opencode-docs to ~/.opencode-docs

echo "OpenCode Docs Installer v0.4.0"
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
    esac
done

# Detect OS type
if [[ "$OSTYPE" == "darwin"* ]]; then
    OS_TYPE="macos"
    echo "✓ Detected macOS"
elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    OS_TYPE="linux"
    echo "✓ Detected Linux"
else
    echo "❌ Error: Unsupported OS type: $OSTYPE"
    echo "This installer supports macOS and Linux only"
    exit 1
fi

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


# Function to find existing installations from configs
find_existing_installations() {
    local paths=()

    # Check command file for paths
    if [[ -f ~/.opencode/commands/docs.md ]]; then
        # Look for paths in the command file
        # v0.1 format: LOCAL DOCS AT: /path/to/opencode-docs/docs/
        # v0.2+ format: Execute: /path/to/opencode-docs/helper.sh
        while IFS= read -r line; do
            # v0.1 format
            if [[ "$line" =~ LOCAL\ DOCS\ AT:\ ([^[:space:]]+)/docs/ ]]; then
                local path="${BASH_REMATCH[1]}"
                path="${path/#\~/$HOME}"
                [[ -d "$path" ]] && paths+=("$path")
            fi
            # v0.2+ format
            if [[ "$line" =~ Execute:.*opencode-docs ]]; then
                # Extract path from various formats
                local path=$(echo "$line" | grep -o '[^ "]*opencode-docs[^ "]*' | head -1)
                path="${path/#\~/$HOME}"

                # Get directory part
                if [[ -d "$path" ]]; then
                    paths+=("$path")
                elif [[ -d "$(dirname "$path")" ]] && [[ "$(basename "$(dirname "$path")")" == "opencode-docs" ]]; then
                    paths+=("$(dirname "$path")")
                fi
            fi
        done < ~/.opencode/commands/docs.md
    fi

    # Check settings.json hooks for paths
    if [[ -f ~/.opencode/settings.json ]]; then
        local hooks=$(jq -r '.hooks.PreToolUse[]?.hooks[]?.command // empty' ~/.opencode/settings.json 2>/dev/null)
        while IFS= read -r cmd; do
            if [[ "$cmd" =~ opencode-docs ]]; then
                # Extract paths from v0.1 complex hook format
                # Look for patterns like: "/path/to/opencode-docs/.last_check"
                local v01_paths=$(echo "$cmd" | grep -o '"[^"]*opencode-docs[^"]*"' | sed 's/"//g' || true)
                while IFS= read -r path; do
                    [[ -z "$path" ]] && continue
                    # Extract just the directory part
                    if [[ "$path" =~ (.*/opencode-docs)(/.*)?$ ]]; then
                        path="${BASH_REMATCH[1]}"
                        path="${path/#\~/$HOME}"
                        [[ -d "$path" ]] && paths+=("$path")
                    fi
                done <<< "$v01_paths"

                # Also try v0.2+ simpler format
                local found=$(echo "$cmd" | grep -o '[^ "]*opencode-docs[^ "]*' || true)
                while IFS= read -r path; do
                    [[ -z "$path" ]] && continue
                    path="${path/#\~/$HOME}"
                    # Clean up path to get the opencode-docs directory
                    if [[ "$path" =~ (.*/opencode-docs)(/.*)?$ ]]; then
                        path="${BASH_REMATCH[1]}"
                    fi
                    [[ -d "$path" ]] && paths+=("$path")
                done <<< "$found"
            fi
        done <<< "$hooks"
    fi

    # Also check current directory if running from an installation
    if [[ -f "./docs/docs_manifest.json" && "$(pwd)" != "$INSTALL_DIR" ]]; then
        paths+=("$(pwd)")
    fi

    # Deduplicate and exclude new location
    if [[ ${#paths[@]} -gt 0 ]]; then
        printf '%s\n' "${paths[@]}" | grep -v "^$INSTALL_DIR$" | sort -u
    fi
}

# Function to migrate from old location
migrate_installation() {
    local old_dir="$1"

    echo "📦 Found existing installation at: $old_dir"
    echo "   Migrating to: $INSTALL_DIR"
    echo ""

    # Check if old dir has uncommitted changes
    local should_preserve=false
    if [[ -d "$old_dir/.git" ]]; then
        cd "$old_dir"
        if [[ -n "$(git status --porcelain 2>/dev/null)" ]]; then
            should_preserve=true
            echo "⚠️  Uncommitted changes detected in old installation"
        fi
        cd - >/dev/null
    fi

    # Fresh install at new location
    echo "Installing fresh at ~/.opencode-docs..."
    git clone -b "$INSTALL_BRANCH" https://codeberg.org/zcutlip/opencode-docs.git "$INSTALL_DIR"
    cd "$INSTALL_DIR"

    # Remove old directory if safe
    if [[ "$should_preserve" == "false" ]]; then
        echo "Removing old installation..."
        rm -rf "$old_dir"
        echo "✓ Old installation removed"
    else
        echo ""
        echo "ℹ️  Old installation preserved at: $old_dir"
        echo "   (has uncommitted changes)"
    fi

    echo ""
    echo "✅ Migration complete!"
}

# Function to safely update git repository
safe_git_update() {
    local repo_dir="$1"
    cd "$repo_dir"

    # Get current branch
    local current_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown")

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
        local non_manifest_conflicts=$(git status --porcelain | grep "^UU\|^AA\|^DD" | grep -v "docs/docs_manifest.json" 2>/dev/null)
        if [[ -n "$non_manifest_conflicts" ]]; then
            has_conflicts=true
            needs_user_confirmation=true
        fi

        # Check for uncommitted changes (but ignore docs_manifest.json - that's expected)
        local non_manifest_changes=$(git status --porcelain | grep -v "docs/docs_manifest.json" 2>/dev/null)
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
        local manifest_only_changes=$(git status --porcelain | grep "docs/docs_manifest.json" 2>/dev/null)
        if [[ -n "$manifest_only_changes" ]]; then
            local conflict_type=$(echo "$manifest_only_changes" | grep "^UU")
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

# Function to cleanup old installations
cleanup_old_installations() {
    # Use the global OLD_INSTALLATIONS array that was populated before config updates
    if [[ ${#OLD_INSTALLATIONS[@]} -eq 0 ]]; then
        return
    fi

    echo ""
    echo "Cleaning up old installations..."
    echo "Found ${#OLD_INSTALLATIONS[@]} old installation(s) to remove:"

    for old_dir in "${OLD_INSTALLATIONS[@]}"; do
        # Skip empty paths
        if [[ -z "$old_dir" ]]; then
            continue
        fi

        echo "  - $old_dir"

        # Check if it has uncommitted changes
        if [[ -d "$old_dir/.git" ]]; then
            cd "$old_dir"
            if [[ -z "$(git status --porcelain 2>/dev/null)" ]]; then
                cd - >/dev/null
                rm -rf "$old_dir"
                echo "    ✓ Removed (clean)"
            else
                cd - >/dev/null
                echo "    ⚠️  Preserved (has uncommitted changes)"
            fi
        else
            echo "    ⚠️  Preserved (not a git repo)"
        fi
    done
}

# Main installation logic
echo ""

# Always find old installations first (before any config changes)
echo "Checking for existing installations..."
existing_installs=()
while IFS= read -r line; do
    [[ -n "$line" ]] && existing_installs+=("$line")
done < <(find_existing_installations)
if [[ ${#existing_installs[@]} -gt 0 ]]; then
    OLD_INSTALLATIONS=("${existing_installs[@]}")  # Save for later cleanup
else
    OLD_INSTALLATIONS=()  # Initialize empty array
fi

if [[ ${#existing_installs[@]} -gt 0 ]]; then
    echo "Found ${#existing_installs[@]} existing installation(s):"
    for install in "${existing_installs[@]}"; do
        echo "  - $install"
    done
    echo ""
fi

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
        # Need to install at new location
        if [[ ${#existing_installs[@]} -gt 0 ]]; then
            # Migrate from old location
            old_install="${existing_installs[0]}"
            migrate_installation "$old_install"
        else
            # Fresh installation
            echo "No existing installation found"
            echo "Installing fresh to ~/.opencode-docs..."

            git clone -b "$INSTALL_BRANCH" https://codeberg.org/zcutlip/opencode-docs.git "$INSTALL_DIR"
            cd "$INSTALL_DIR"
        fi
    fi
fi

# Now we're in $INSTALL_DIR, set up the new script-based system
echo ""
echo "Setting up OpenCode Docs v0.4.0..."

# Copy helper script from template
echo "Installing helper script..."
if [[ -f "$INSTALL_DIR/scripts/opencode-docs-helper.sh.template" ]]; then
    cp "$INSTALL_DIR/scripts/opencode-docs-helper.sh.template" "$INSTALL_DIR/opencode-docs-helper.sh"
    chmod +x "$INSTALL_DIR/opencode-docs-helper.sh"
    echo "✓ Helper script installed"
else
    echo "  ⚠️  Template file missing, attempting recovery..."
    # Try to fetch just the template file
    if curl -fsSL "https://codeberg.org/zcutlip/opencode-docs/raw/branch/$INSTALL_BRANCH/scripts/opencode-docs-helper.sh.template" -o "$INSTALL_DIR/opencode-docs-helper.sh" 2>/dev/null; then
        chmod +x "$INSTALL_DIR/opencode-docs-helper.sh"
        echo "  ✓ Helper script downloaded directly"
    else
        echo "  ❌ Failed to install helper script"
        echo "  Please check your installation and try again"
        exit 1
    fi
fi

# Always update command (in case it points to old location)
echo "Setting up /docs command..."
mkdir -p ~/.opencode/commands

# Remove old command if it exists
if [[ -f ~/.opencode/commands/docs.md ]]; then
    echo "  Updating existing command..."
fi

# Create simplified docs command
cat > ~/.opencode/commands/docs.md << 'EOF'
Execute the OpenCode Docs helper script at ~/.opencode-docs/opencode-docs-helper.sh

Usage:
- /docs - List all available documentation topics
- /docs <topic> - Read specific documentation with link to official docs
- /docs -t - Check sync status without reading a doc
- /docs -t <topic> - Check freshness then read documentation
- /docs whats new - Show recent documentation changes (or "what's new")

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
The helper script handles all functionality including auto-updates.

Execute: ~/.opencode-docs/opencode-docs-helper.sh "$ARGUMENTS"
EOF

echo "✓ Created /docs command"

# Always update hook (remove old ones pointing to wrong location)
echo "Setting up automatic updates..."

# Simple hook that just calls the helper script
HOOK_COMMAND="~/.opencode-docs/opencode-docs-helper.sh hook-check"

if [ -f ~/.opencode/settings.json ]; then
    # Update existing settings.json
    echo "  Updating OpenCode settings..."

    # First remove ALL hooks that contain "opencode-docs" anywhere in the command
    # This catches old installations at any path
    jq '.hooks.PreToolUse = [(.hooks.PreToolUse // [])[] | select(.hooks[0].command | contains("opencode-docs") | not)]' ~/.opencode/settings.json > ~/.opencode/settings.json.tmp

    # Then add our new hook
    jq --arg cmd "$HOOK_COMMAND" '.hooks.PreToolUse = [(.hooks.PreToolUse // [])[]] + [{"matcher": "Read", "hooks": [{"type": "command", "command": $cmd}]}]' ~/.opencode/settings.json.tmp > ~/.opencode/settings.json
    rm -f ~/.opencode/settings.json.tmp
    echo "✓ Updated OpenCode settings"
else
    # Create new settings.json
    echo "  Creating OpenCode settings..."
    jq -n --arg cmd "$HOOK_COMMAND" '{
        "hooks": {
            "PreToolUse": [
                {
                    "matcher": "Read",
                    "hooks": [
                        {
                            "type": "command",
                            "command": $cmd
                        }
                    ]
                }
            ]
        }
    }' > ~/.opencode/settings.json
    echo "✓ Created OpenCode settings"
fi

# Note: Do NOT modify docs_manifest.json - it's tracked by git and would break updates

# Clean up old installations now that v0.4 is set up
cleanup_old_installations

# Success message
echo ""
echo "✅ OpenCode Docs v0.4.0 installed successfully!"
echo ""
echo "📚 Command: /docs (user)"

if [[ "$DEV_MODE" == "true" ]]; then
    echo "🔧 Development mode: linked to $(pwd)"
    echo "📂 Location: ~/.opencode-docs (symlink)"
    echo ""
    echo "Usage examples:"
    echo "  /docs config          # Read config documentation"
    echo "  /docs -t             # Check when docs were last updated"
    echo "  /docs what's new    # See recent documentation changes"
    echo ""
    echo "⚠️  Auto-updates: Disabled in development mode"
    echo "  (Hook is installed but no-ops to avoid clobbering your work)"
else
    echo "📂 Location: ~/.opencode-docs"
    echo ""
    echo "Usage examples:"
    echo "  /docs config          # Read config documentation"
    echo "  /docs -t             # Check when docs were last updated"
    echo "  /docs what's new    # See recent documentation changes"
    echo ""
    echo "🔄 Auto-updates: Enabled - syncs automatically when GitHub has newer content"
fi

echo ""
echo "Available topics:"
ls "$INSTALL_DIR/docs" | grep '\.md$' | sed 's/\.md$//' | sort | column -c 60
echo ""
echo "⚠️  Note: Restart OpenCode for auto-updates to take effect"
