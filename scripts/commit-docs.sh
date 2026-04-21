#!/bin/sh
set -eu

# Global state
CREATE_TAG=0
REPO_ROOT=""
DATE=""

# Print usage and exit
usage() {
    cat << 'EOF'
Usage: commit-docs.sh [OPTIONS]

Automatically commit changes to the docs/ directory with a formatted message.

Options:
  -h, --help    Show this help message and exit
  -t, --tag     Create a git tag after committing (auto-versioned as YYYY-MM-DD.NNN)

The script will:
  - Stage all changes in docs/
  - Generate a commit message with the current date
  - List all modified, added, and deleted files
  - Mark deleted files with (deleted) suffix
  - Commit locally (does not push)

When using -t/--tag, the tag will only be created if:
  - The working tree is clean (no uncommitted changes)
  - There are new commits since the last tag

Example commit message:
  Update OpenCode docs - 2026-04-20

  - docs/agents.md
  - docs/config.md
  - docs/old-page.md (deleted)
EOF
    exit 0
}

# Parse command line arguments
# Returns: sets CREATE_TAG global
parse_args() {
    while [ $# -gt 0 ]; do
        case "$1" in
            -h|--help)
                usage
                ;;
            -t|--tag)
                CREATE_TAG=1
                shift
                ;;
            *)
                echo "Error: Unknown option: $1" >&2
                echo "Use -h or --help for usage information" >&2
                exit 1
                ;;
        esac
    done
}

# Check if there are changes in docs/ directory
# Returns: 0 if changes exist, 1 if no changes
has_docs_changes() {
    if git diff --name-only -- docs/ | grep -q . 2>/dev/null; then
        return 0
    fi
    if git diff --cached --name-only -- docs/ | grep -q . 2>/dev/null; then
        return 0
    fi
    return 1
}

# Stage and commit docs changes
# Returns: 0 = committed successfully, 1 = nothing to commit, 2 = commit failed
commit_docs() {
    # Stage all changes in docs/
    if ! git add docs/ 2>/dev/null; then
        return 1
    fi

    # Check if anything was staged
    if ! git diff --cached --quiet -- docs/ 2>/dev/null; then
        : # Changes staged, proceed
    else
        return 1
    fi

    # Create temp file for commit message
    MSG_FILE="$(mktemp)"
    trap 'rm -f "$MSG_FILE"' EXIT

    # Write header
    printf 'Update OpenCode docs - %s\n\n' "$DATE" > "$MSG_FILE"

    # Get list of changed files and format them
    git diff --name-status --cached -- docs/ | while IFS= read -r line; do
        status="$(printf '%s' "$line" | cut -c1)"
        file="$(printf '%s' "$line" | cut -f2)"

        case "$status" in
            D)
                printf -- '- %s (deleted)\n' "$file" >> "$MSG_FILE"
                ;;
            *)
                printf -- '- %s\n' "$file" >> "$MSG_FILE"
                ;;
        esac
    done

    # Commit with the generated message
    if ! git commit -F "$MSG_FILE" 2>/dev/null; then
        return 2
    fi

    return 0
}

# Check tag guard conditions
# Returns: 0 if guards pass, 1 if guards fail (prints error to stderr)
check_tag_guards() {
    # Guard 1: Working tree must be clean (no uncommitted changes)
    if ! git diff --quiet 2>/dev/null || ! git diff --cached --quiet 2>/dev/null; then
        echo "Error: Cannot tag — uncommitted changes remain in the working tree" >&2
        return 1
    fi

    # Guard 2: There must be commits since the last tag
    LAST_TAG="$(git describe --tags --abbrev=0 2>/dev/null || true)"
    if [ -n "$LAST_TAG" ]; then
        if [ "$(git rev-parse "$LAST_TAG" 2>/dev/null)" = "$(git rev-parse HEAD 2>/dev/null)" ]; then
            echo "Error: Cannot tag — no new commits since the last tag ($LAST_TAG)" >&2
            return 1
        fi
    fi

    return 0
}

# Create a git tag with auto-computed version
# Returns: 0 if tagged successfully, 1 if failed
create_tag() {
    # Compute tag version: YYYY-MM-DD.NNN
    existing_patches=$(git tag -l "${DATE}.*" 2>/dev/null | sed "s/^${DATE}\.//" | sort -n | tail -1)
    if [ -z "$existing_patches" ]; then
        patch="000"
    else
        patch=$(printf '%03d' $((existing_patches + 1)))
    fi
    TAG="${DATE}.${patch}"

    # Create the tag
    if ! git tag "$TAG" 2>/dev/null; then
        echo "Error: Failed to create tag $TAG" >&2
        return 1
    fi

    echo "Tagged: ${TAG}"
    return 0
}

# Main orchestrator
main() {
    # Get the repository root directory
    REPO_ROOT="$(git rev-parse --show-toplevel 2>/dev/null)"
    if [ -z "$REPO_ROOT" ]; then
        echo "Error: Not in a git repository" >&2
        exit 1
    fi
    cd "$REPO_ROOT"

    # Get the current date
    DATE="$(date +'%Y-%m-%d')"

    # Parse arguments
    parse_args "$@"

    # --- Commit phase ---
    if has_docs_changes; then
        commit_result=0
        commit_docs || commit_result=$?
        case $commit_result in
            0)
                COMMIT_HASH="$(git rev-parse --short HEAD 2>/dev/null)"
                echo "Committed docs changes: ${COMMIT_HASH}"
                ;;
            1)
                echo "No docs changes to commit"
                ;;
            2)
                echo "Error: Failed to commit docs changes" >&2
                exit 1
                ;;
        esac
    else
        echo "No docs changes to commit"
    fi

    # --- Tag phase (only if -t was requested) ---
    if [ "$CREATE_TAG" -eq 1 ]; then
        check_tag_guards || exit 1
        create_tag || exit 1
    fi
}

# Run main
main "$@"
