#!/bin/bash
set -euo pipefail

# OpenCode Documentation Mirror - Smart Uninstaller
# Dynamically finds and removes all installations

echo "OpenCode Documentation Mirror - Uninstaller"
echo "=============================================="
echo ""

# Find all installations from configs
find_all_installations() {
    local paths=()
	local path

    # From command file - check both new and old names
    local cmd_file
    for cmd_file in oc-docs.md docs.md; do
        local cf="$HOME/.config/opencode/commands/${cmd_file}"
        cf="${cf/#\~/$HOME}"
        if [[ -f "$cf" ]]; then
            while IFS= read -r line; do
                if [[ "$line" =~ Execute:.*opencode-docs ]]; then
                    path=$(echo "$line" | grep -o '[^ "]*opencode-docs[^ "]*' | head -1)
                    path="${path/#\~/$HOME}"

                    # Get directory part
                    if [[ -d "$path" ]]; then
                        paths+=("$path")
                    elif [[ -d "$(dirname "$path")" ]] && [[ "$(basename "$(dirname "$path")")" == "opencode-docs" ]]; then
                        paths+=("$(dirname "$path")")
                    fi
                fi
            done < "$cf"
        fi
    done

    # Deduplicate - handle empty array case
    if [[ ${#paths[@]} -gt 0 ]]; then
        printf '%s\n' "${paths[@]}" | sort -u
    fi
}

# Main uninstall logic
installations=()
while IFS= read -r line; do
    installations+=("$line")
done < <(find_all_installations)

if [[ ${#installations[@]} -gt 0 ]]; then
    echo "Found installations at:"
    for path in "${installations[@]}"; do
        echo "  📁 $path"
    done
    echo ""
fi

echo "This will remove:"
echo "  • The /oc-docs command from ~/.config/opencode/commands/oc-docs.md"
echo "  • The opencode-docs skill from ~/.config/opencode/skills/opencode-docs/"
if [[ ${#installations[@]} -gt 0 ]]; then
    echo "  • Installation directories (if safe to remove)"
fi
echo ""

read -p "Continue? (y/N): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    echo "Cancelled."
    exit 0
fi

# Remove command file(s) - check both new and old names
for cmd_file in oc-docs.md docs.md; do
    if [[ -f ~/.config/opencode/commands/${cmd_file} ]]; then
        if grep -q "opencode-docs-helper.sh" ~/.config/opencode/commands/${cmd_file} 2>/dev/null; then
            rm -f ~/.config/opencode/commands/${cmd_file}
            echo "✓ Removed /oc-docs command (${cmd_file})"
        else
            echo "⚠️  Preserved ~/.config/opencode/commands/${cmd_file} (not ours)"
        fi
    fi
done

# Remove skill
if [[ -d ~/.config/opencode/skills/opencode-docs ]]; then
    rm -rf ~/.config/opencode/skills/opencode-docs
    echo "✓ Removed opencode-docs skill"
fi

# Remove directories
if [[ ${#installations[@]} -gt 0 ]]; then
    echo ""
    for path in "${installations[@]}"; do
        if [[ ! -d "$path" ]]; then
            continue
        fi

        if [[ -d "$path/.git" ]]; then
            # Save current directory
            current_dir=$(pwd)
            cd "$path"

            if [[ -z "$(git status --porcelain 2>/dev/null)" ]]; then
                cd "$current_dir"
                rm -rf "$path"
                echo "✓ Removed $path (clean git repo)"
            else
                cd "$current_dir"
                echo "⚠️  Preserved $path (has uncommitted changes)"
            fi
        else
            echo "⚠️  Preserved $path (not a git repo)"
        fi
    done
fi

echo ""
echo "✅ Uninstall complete!"
echo ""
echo "To reinstall:"
echo "curl -fsSL https://codeberg.org/zcutlip/opencode-docs/raw/branch/main/install.sh | bash"
