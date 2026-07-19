#!/bin/bash
set -euo pipefail
# OpenCode Documentation Helper Script
# This script handles all /oc-docs command functionality
# Installation path: ~/.opencode-docs/opencode-docs-helper.sh
# Version is synced from version.txt by scripts/stamp-version.sh

# Script version
SCRIPT_VERSION="0.4.0"

# Fixed installation path (no need for placeholder replacement)
DOCS_PATH="$HOME/.opencode-docs"
MANIFEST="$DOCS_PATH/docs/docs_manifest.json"

# Detect development mode (symlinked installation)
DEV_MODE=false
if [[ -L "$DOCS_PATH" ]]; then
    DEV_MODE=true
fi

# No colors since they don't work in terminal anyway

# Enhanced sanitize function to prevent command injection
sanitize_input() {
    # Remove ALL shell metacharacters and control characters
    # Only allow alphanumeric, spaces, hyphens, underscores, periods, commas, apostrophes, and question marks
    echo "$1" | sed 's/[^a-zA-Z0-9 _.,'\''?-]//g' | sed 's/  */ /g' | sed 's/^ *//;s/ *$//'
}

# Function to print documentation header
print_doc_header() {
    echo "📚 COMMUNITY MIRROR: https://codeberg.org/zcutlip/opencode-docs"
    echo "📖 OFFICIAL DOCS: https://opencode.ai/docs"
    echo ""
}


# Function to auto-update docs if needed
auto_update() {
    # No-op in development mode
    if [[ "$DEV_MODE" == "true" ]]; then
        return 0
    fi
    cd "$DOCS_PATH" 2>/dev/null || return 1

    # Get current branch
    local BRANCH
    BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "main")

    # Quick fetch to check for updates (fast)
    if ! git fetch --quiet origin "$BRANCH" 2>/dev/null; then
        # Current branch doesn't exist on origin, try main
        if ! git fetch --quiet origin main 2>/dev/null; then
            # Fetch failed - can't sync
            return 2
        fi
        # Use main branch for comparison
        BRANCH="main"
    fi

    local LOCAL
    LOCAL=$(git rev-parse HEAD 2>/dev/null)
    local REMOTE
    REMOTE=$(git rev-parse origin/"$BRANCH" 2>/dev/null)

    # Check if we're behind remote (important: not ahead)
    local BEHIND
    BEHIND=$(git rev-list HEAD..origin/"$BRANCH" --count 2>/dev/null || echo "0")

    if [[ "$LOCAL" != "$REMOTE" ]] && [[ "$BEHIND" -gt 0 ]]; then
        # We're behind - safe to pull
        echo "🔄 Updating documentation..." >&2
        git pull --quiet origin "$BRANCH" 2>&1 | grep -v "Merge made by" || true

        # Check if installer needs updating
        local INSTALLER_VERSION=$SCRIPT_VERSION
            local VERSION_INT
            VERSION_INT=$(echo "$INSTALLER_VERSION" | sed 's/^0\.//' | cut -d. -f1)

        if [[ $VERSION_INT -ge 3 ]]; then
            echo "🔧 Updating OpenCode Docs installer..." >&2
            ./install.sh >/dev/null 2>&1
        fi
    fi

    return 0  # Success (either updated or already up-to-date)
}

# Function to show documentation sync status
show_freshness() {
    print_doc_header

    # Read manifest
    if [[ ! -f "$MANIFEST" ]]; then
        echo "❌ Error: Documentation not found at ~/.opencode-docs"
        echo "Please reinstall with:"
        echo "curl -fsSL https://codeberg.org/zcutlip/opencode-docs/raw/branch/main/install.sh | bash"
        exit 1
    fi

    # Try to sync with Codeberg
    auto_update
    local sync_status=$?

    if [[ $sync_status -eq 2 ]]; then
        echo "⚠️  Could not sync with Codeberg (using local cache)"
        echo "Check your internet connection or Codeberg access"
    else
        # Check if we're ahead or behind
        cd "$DOCS_PATH" 2>/dev/null || exit 1
        local BRANCH
        BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "main")
        # If current branch didn't exist on origin, compare to main
        local COMPARE_BRANCH="$BRANCH"
        if ! git rev-parse --verify origin/"$BRANCH" >/dev/null 2>&1; then
            COMPARE_BRANCH="main"
        fi
        local AHEAD
        AHEAD=$(git rev-list origin/"$COMPARE_BRANCH"..HEAD --count 2>/dev/null || echo "0")
        local BEHIND
        BEHIND=$(git rev-list HEAD..origin/"$COMPARE_BRANCH" --count 2>/dev/null || echo "0")

        if [[ "$AHEAD" -gt 0 ]]; then
            echo "⚠️  Local version is ahead of GitHub by $AHEAD commit(s)"
        elif [[ "$BEHIND" -gt 0 ]]; then
            echo "⚠️  Local version is behind GitHub by $BEHIND commit(s)"
        else
            echo "✅ You have the latest documentation"
        fi
    fi

    # Show current branch and version
    cd "$DOCS_PATH" 2>/dev/null || exit 1
    local BRANCH
    BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "unknown")
    echo "📍 Branch: ${BRANCH}"
    echo "📦 Version: ${SCRIPT_VERSION}"
}

# Function to read documentation
read_doc() {
    local topic
    topic=$(sanitize_input "$1")

    # Strip .md extension if user included it (they're being helpful!)
    topic="${topic%.md}"

    local official_path
    official_path="$DOCS_PATH/docs/${topic}.md"
    local errata_path
    errata_path="$DOCS_PATH/docs/errata/${topic}.md"

    local has_official
    has_official=false
    local has_errata
    has_errata=false
    [[ -f "$official_path" ]] && has_official=true
    [[ -f "$errata_path" ]] && has_errata=true

    if [[ "$has_official" == "true" ]] || [[ "$has_errata" == "true" ]]; then
        print_doc_header

        # Quick check if we're up to date (0.37s)
        cd "$DOCS_PATH" 2>/dev/null || exit 1
        local BRANCH
        BRANCH=$(git rev-parse --abbrev-ref HEAD 2>/dev/null || echo "main")
        local VERSION=$SCRIPT_VERSION

        # Do the fetch to check status
        local COMPARE_BRANCH="$BRANCH"
        if ! git fetch --quiet origin "$BRANCH" 2>/dev/null; then
            # Try main if current branch doesn't exist on origin
            if git fetch --quiet origin main 2>/dev/null; then
                COMPARE_BRANCH="main"
            else
                echo "⚠️  Could not check Codeberg for updates - using cached docs (v$VERSION, $BRANCH)"
                echo ""
                if [[ "$has_official" == "true" ]]; then
                    cat "$official_path"
                fi
                if [[ "$has_errata" == "true" ]]; then
                    if [[ "$has_official" == "true" ]]; then
                        echo "========================================================================"
                        echo "SUPPLEMENTARY DOCUMENTATION (ERRATA)"
                        echo "========================================================================"
                        echo "The following content provides additional details, corrections, and"
                        echo "undocumented features not covered in the official OpenCode documentation above."
                        echo "This supplementary material is generated through automated analysis of the"
                        echo "OpenCode source code. Accuracy is best-effort and content may reflect behaviors"
                        echo "that are experimental, internal, or subject to change."
                        echo "========================================================================"
                        echo ""
                    fi
                    cat "$errata_path"
                fi
                echo ""
                echo "📖 Official page: https://opencode.ai/docs/$topic"
                return
            fi
        fi

        local LOCAL
        LOCAL=$(git rev-parse HEAD 2>/dev/null)
        local REMOTE
        REMOTE=$(git rev-parse origin/"$COMPARE_BRANCH" 2>/dev/null)
        local BEHIND
        BEHIND=$(git rev-list HEAD..origin/"$COMPARE_BRANCH" --count 2>/dev/null || echo "0")

        if [[ "$LOCAL" != "$REMOTE" ]] && [[ "$BEHIND" -gt 0 ]]; then
            # We're behind - safe to update
            echo "🔄 Updating to latest documentation..."
            git pull --quiet origin "$COMPARE_BRANCH" 2>&1 | grep -v "Merge made by" || true

            # Check if installer needs updating
            local INSTALLER_VERSION=$SCRIPT_VERSION
        local VERSION_INT
        VERSION_INT=$(echo "$INSTALLER_VERSION" | sed 's/^0\.//' | cut -d. -f1)

            if [[ $VERSION_INT -ge 3 ]]; then
                ./install.sh >/dev/null 2>&1
            fi
            echo "✅ Updated to latest (v$VERSION, $BRANCH)"
        else
            local AHEAD
            AHEAD=$(git rev-list origin/"$COMPARE_BRANCH"..HEAD --count 2>/dev/null || echo "0")
            if [[ "$AHEAD" -gt 0 ]]; then
                echo "⚠️  Using local development version (v$VERSION, $BRANCH, +$AHEAD commits)"
            else
                echo "✅ You have the latest docs (v$VERSION, $BRANCH)"
            fi
        fi
        echo ""

        if [[ "$has_official" == "true" ]]; then
            cat "$official_path"
        fi
        if [[ "$has_errata" == "true" ]]; then
            if [[ "$has_official" == "true" ]]; then
                echo ""
                echo "========================================================================"
                echo "SUPPLEMENTARY DOCUMENTATION (ERRATA)"
                echo "========================================================================"
                echo "The following content provides additional details, corrections, and"
                echo "undocumented features not covered in the official OpenCode documentation above."
                echo "This supplementary material is generated through automated analysis of the"
                echo "OpenCode source code. Accuracy is best-effort and content may reflect behaviors"
                echo "that are experimental, internal, or subject to change."
                echo "========================================================================"
                echo ""
            fi
            cat "$errata_path"
        fi
        echo ""
        echo "📖 Official page: https://opencode.ai/docs/$topic"
    else
        # Always show search interface - never error messages
        print_doc_header
        echo "🔍 Searching for: $topic"
        echo ""

        # Try to extract keywords from the topic
        local keywords
        keywords=$(echo "$topic" | grep -o '[a-zA-Z0-9_-]\+' | grep -v -E '^(tell|me|about|explain|what|is|are|how|do|to|show|find|search|the|for|in)$' | tr '\n' ' ')

        if [[ -n "$keywords" ]]; then
            # Search for matching topics - escape the pattern
            local escaped_keywords
            # shellcheck disable=SC2001,SC2016
            escaped_keywords=$(echo "$keywords" | sed 's/[[\.*^$()+?{|]/\\&/g')
            local matches=""
            local keyword_pattern
            keyword_pattern=$(echo "$escaped_keywords" | tr ' ' '|')
            local basename
            for file in "$DOCS_PATH"/docs/*.md; do
                [[ -f "$file" ]] || continue
                basename=$(basename "$file" .md)
                if echo "$basename" | grep -qi -E "$keyword_pattern"; then
                    matches="${matches}${basename}"$'\n'
                fi
            done
            matches=$(echo "$matches" | sort)

            if [[ -n "$matches" ]]; then
                echo "Found these related topics:"
                echo "$matches" | while IFS= read -r line; do
                    printf '  • %s\n' "$line"
                done
                echo ""
                echo "Try: /oc-docs <topic> to read a specific document"
            else
                echo "No exact matches found. Here are all available topics:"
                for file in "$DOCS_PATH"/docs/*.md; do
                    [[ -f "$file" ]] || continue
                    basename "$file" .md
                done | sort | column -c 80
            fi
        else
            echo "Available topics:"
            for file in "$DOCS_PATH"/docs/*.md; do
                [[ -f "$file" ]] || continue
                basename "$file" .md
            done | sort | column -c 80
        fi
        echo ""
        echo "💡 Tip: Use grep to search across all docs: cd ~/.opencode-docs && grep -r 'search term' docs/"
    fi
}

# Function to list available documentation
list_docs() {
    print_doc_header

    # Auto-update to ensure fresh list
    auto_update

    echo "Official documentation:"
    echo ""
    for file in "$DOCS_PATH"/docs/*.md; do
        [[ -f "$file" ]] || continue
        basename "$file" .md
    done | sort | column -c 80
    echo ""

    # Find errata-only topics (no matching official doc)
    local errata_only
    errata_only=""
    local basename
    for file in "$DOCS_PATH"/docs/errata/*.md; do
        [[ -f "$file" ]] || continue
        basename=$(basename "$file" .md)
        if [[ ! -f "$DOCS_PATH/docs/${basename}.md" ]]; then
            errata_only="${errata_only}${basename}"$'\n'
        fi
    done
    if [[ -n "$errata_only" ]]; then
        echo "Additional topics (from errata):"
        echo ""
        echo "$errata_only" | sort | column -c 80
        echo ""
    fi

    echo "Usage: /oc-docs <topic> or /oc-docs -t to check freshness"
}

# Function to show what's new (simplified version)
whats_new() {
    # Temporarily disable strict error handling for this function
    set +e

    print_doc_header

    # Auto-update first (synchronous - we need latest git history)
    auto_update || true  # Don't fail if auto-update fails

    cd "$DOCS_PATH" 2>/dev/null || {
        echo "❌ Error: Could not access documentation directory"
        return 1
    }

    echo "📚 Recent documentation updates:"
    echo ""

    # Get recent commits (simplified - just show all doc commits)
    local count=0

    # Show recent commits
    while IFS= read -r commit_line && [[ $count -lt 5 ]]; do
        local hash
        hash=$(echo "$commit_line" | cut -d' ' -f1)
        local date
        date=$(git show -s --format=%cr "$hash" 2>/dev/null || echo "unknown")

        echo "• $date:"
        echo "  📎 https://codeberg.org/zcutlip/opencode-docs/commit/$hash"

        # Show which docs changed
        local changed_docs
        changed_docs=$(git diff-tree --no-commit-id --name-only -r "$hash" -- docs/*.md 2>/dev/null | sed 's|docs/||' | sed 's|\.md$||' | head -5)
        if [[ -n "$changed_docs" ]]; then
            echo "$changed_docs" | while read -r doc; do
                [[ -n "$doc" ]] && echo "  📄 $doc: https://opencode.ai/docs/$doc"
            done
        fi
        echo ""
        ((count++))
    done < <(git log --oneline -10 -- docs/*.md 2>/dev/null | grep -v "Merge" || true)

    if [[ $count -eq 0 ]]; then
        echo "No recent documentation updates found."
        echo ""
    fi

    echo "📎 Full changelog: https://codeberg.org/zcutlip/opencode-docs/commits/branch/main"
    echo "📚 COMMUNITY MIRROR - NOT AFFILIATED WITH OPENCODE"

    # Re-enable strict error handling
    set -e

    # Ensure we always exit successfully
    return 0
}

# Function for uninstall
uninstall() {
    print_doc_header
    echo "To uninstall OpenCode Documentation Mirror"
    echo "==========================================="
    echo ""

    echo "This will remove:"
    echo "  • The /oc-docs command from ~/.config/opencode/commands/oc-docs.md"
    echo "  • Auto-updates happen when you run /oc-docs (no background hook)"
    echo "  • The installation directory ~/.opencode-docs"
    echo ""

    echo "Run this command in your terminal:"
    echo ""
    echo "  ~/.opencode-docs/uninstall.sh"
    echo ""
    echo "Or to skip confirmation:"
    echo "  echo 'y' | ~/.opencode-docs/uninstall.sh"
    echo ""
}

# Store original arguments for flag checking
FULL_ARGS="$*"

# Check if arguments start with -t flag (before sanitization)
if [[ "$FULL_ARGS" =~ ^-t([[:space:]]+(.*))?$ ]]; then
    show_freshness
    remaining_args="${BASH_REMATCH[2]}"
    if [[ "$remaining_args" =~ ^what.?s?[[:space:]]?new.*$ ]]; then
        echo ""
        whats_new
    elif [[ -n "$remaining_args" ]]; then
        echo ""
        read_doc "$(sanitize_input "$remaining_args")"
    fi
    exit 0
elif [[ "$FULL_ARGS" =~ ^--check([[:space:]]+(.*))?$ ]]; then
    show_freshness
    remaining_args="${BASH_REMATCH[2]}"
    if [[ "$remaining_args" =~ ^what.?s?[[:space:]]?new.*$ ]]; then
        echo ""
        whats_new
    elif [[ -n "$remaining_args" ]]; then
        echo ""
        read_doc "$(sanitize_input "$remaining_args")"
    fi
    exit 0
fi

# Main command handling
case "${1:-}" in
    -t|--check)
        show_freshness
        # Check if remaining args form "what's new"
        shift
        remaining_args="$*"
        if [[ "$remaining_args" =~ ^what.?s?[[:space:]]?new.*$ ]]; then
            echo ""
            whats_new
        elif [[ -n "$remaining_args" ]]; then
            echo ""
            read_doc "$(sanitize_input "$remaining_args")"
        fi
        ;;
    hook-check)
        exit 0
        ;;
    uninstall)
        uninstall
        ;;
    whats-new|whats|what)
        # Handle various forms of "what's new"
        shift
        remaining="$*"
        if [[ "$remaining" =~ new ]] || [[ "$FULL_ARGS" =~ what.*new ]]; then
            whats_new
        else
            # Just "what" without "new" - treat as doc lookup
            read_doc "$(sanitize_input "$1")"
        fi
        ;;
    "")
        list_docs
        ;;
    *)
        # Check if the full arguments match "what's new" pattern
        if [[ "$FULL_ARGS" =~ what.*new ]]; then
            whats_new
        else
            # Default: read documentation
            read_doc "$(sanitize_input "$1")"
        fi
        ;;
esac

# Ensure script always exits successfully
exit 0
