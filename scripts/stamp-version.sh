#!/bin/bash
set -euo pipefail

# stamp-version.sh — Sync version string across all files from version.txt
# Usage: ./scripts/stamp-version.sh
# Reads version.txt, updates VERSION in install.sh and SCRIPT_VERSION in helper script.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

VERSION_FILE="$REPO_ROOT/version.txt"
INSTALL_SH="$REPO_ROOT/install.sh"
HELPER_SH="$REPO_ROOT/scripts/opencode-docs-helper.sh"

# Read target version
if [[ ! -f "$VERSION_FILE" ]]; then
    echo "error: version.txt not found at $VERSION_FILE"
    exit 1
fi

TARGET_VERSION=$(tr -d '[:space:]' < "$VERSION_FILE")

if [[ ! "$TARGET_VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "error: version.txt must contain a semver (e.g. 0.5.0), got: '$TARGET_VERSION'"
    exit 1
fi

# Read current version from install.sh
CURRENT_VERSION=$(grep -o 'VERSION="[^"]*"' "$INSTALL_SH" | head -1 | cut -d'"' -f2)

if [[ "$CURRENT_VERSION" == "$TARGET_VERSION" ]]; then
    echo "Already at version $TARGET_VERSION — nothing to do."
    exit 0
fi

# Stamp install.sh
sed -i '' "s/VERSION=\"$CURRENT_VERSION\"/VERSION=\"$TARGET_VERSION\"/" "$INSTALL_SH"
echo "install.sh: VERSION=\"$CURRENT_VERSION\" → VERSION=\"$TARGET_VERSION\""

# Stamp helper script
HELPER_CURRENT=$(grep -o 'SCRIPT_VERSION="[^"]*"' "$HELPER_SH" | head -1 | cut -d'"' -f2)

if [[ -z "$HELPER_CURRENT" ]]; then
    echo "warning: could not find SCRIPT_VERSION in $HELPER_SH"
else
    sed -i '' "s/SCRIPT_VERSION=\"$HELPER_CURRENT\"/SCRIPT_VERSION=\"$TARGET_VERSION\"/" "$HELPER_SH"
    echo "scripts/opencode-docs-helper.sh: SCRIPT_VERSION=\"$HELPER_CURRENT\" → SCRIPT_VERSION=\"$TARGET_VERSION\""
fi

echo ""
echo "Done. Version synced: $CURRENT_VERSION → $TARGET_VERSION"
echo "Ready to commit and tag."
