#!/bin/sh
set -eu

# Parse arguments
for arg in "$@"; do
    case "$arg" in
        -h|--help)
            cat <<'EOF'
Usage: commit-docs.sh [OPTIONS]

Automatically commit changes to the docs/ directory with a formatted message.

Options:
  -h, --help    Show this help message and exit

The script will:
  - Stage all changes in docs/
  - Generate a commit message with the current date
  - List all modified, added, and deleted files
  - Mark deleted files with (deleted) suffix
  - Commit locally (does not push)

Example commit message:
  Update OpenCode docs - 2026-04-20

  - docs/agents.md
  - docs/config.md
  - docs/old-page.md (deleted)
EOF
            exit 0
            ;;
    esac
done

# Get the repository root directory
REPO_ROOT="$(git rev-parse --show-toplevel)"
cd "$REPO_ROOT"

# Check if there are any changes in docs/ directory
if ! git diff --name-only -- docs/ | grep -q . && ! git diff --cached --name-only -- docs/ | grep -q .; then
    echo "No docs changes to commit"
    exit 0
fi

# Stage all changes in docs/
git add docs/

# Get the current date
DATE="$(date +'%Y-%m-%d')"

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
git commit -F "$MSG_FILE"

# Get the commit hash
COMMIT_HASH="$(git rev-parse --short HEAD)"
echo "Committed docs changes: ${COMMIT_HASH}"
