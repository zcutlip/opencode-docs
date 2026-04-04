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
    
    # From command file
    if [[ -f ~/.opencode/commands/docs.md ]]; then
        while IFS= read -r line; do
            if [[ "$line" =~ Execute:.*opencode-docs ]]; then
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
    
    # From hooks
    if [[ -f ~/.opencode/settings.json ]]; then
        local hooks=$(jq -r '.hooks.PreToolUse[]?.hooks[]?.command // empty' ~/.opencode/settings.json 2>/dev/null)
        while IFS= read -r cmd; do
            if [[ "$cmd" =~ opencode-docs ]]; then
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
echo "  • The /docs command from ~/.opencode/commands/docs.md"
echo "  • All opencode-docs hooks from ~/.opencode/settings.json"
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

# Remove command file
if [[ -f ~/.opencode/commands/docs.md ]]; then
    rm -f ~/.opencode/commands/docs.md
    echo "✓ Removed /docs command"
fi

# Remove hooks
if [[ -f ~/.opencode/settings.json ]]; then
    cp ~/.opencode/settings.json ~/.opencode/settings.json.backup
    
    # Remove ALL hooks containing opencode-docs
    jq '.hooks.PreToolUse = [(.hooks.PreToolUse // [])[] | select(.hooks[0].command | contains("opencode-docs") | not)]' ~/.opencode/settings.json > ~/.opencode/settings.json.tmp
    
    # Clean up empty structures
    jq 'if .hooks.PreToolUse == [] then .hooks |= if . == {PreToolUse: []} then {} else del(.PreToolUse) end else . end | if .hooks == {} then del(.hooks) else . end' ~/.opencode/settings.json.tmp > ~/.opencode/settings.json.tmp2
    
    mv ~/.opencode/settings.json.tmp2 ~/.opencode/settings.json
    rm -f ~/.opencode/settings.json.tmp
    echo "✓ Removed hooks (backup: ~/.opencode/settings.json.backup)"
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
            local current_dir=$(pwd)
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
