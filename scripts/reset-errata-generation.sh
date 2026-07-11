#!/bin/sh
# reset-errata-generation.sh
# Wipes local state used by the errata generation pipeline.
# Must be run from the repository root.

set -eu

# 1. Confirm with the user. Default = no.
printf "This will reset errata generation state:\n"
printf "  - discard local changes under ./docs\n"
printf "  - remove untracked files under ./docs\n"
printf "  - delete /tmp/opencode-discovery\n"
printf "  - delete all /tmp/*.json\n"
printf "Continue? [y/N] "
read -r ans
case "$ans" in
    [yY]|[yY][eE][sS]) ;;
    *) printf "Aborted.\n"; exit 1 ;;
esac

# 2. Discard tracked changes under ./docs.
git checkout ./docs

# 3. Remove untracked files/directories under ./docs.
git clean -fd ./docs/

# 4. Remove the errata generation scratch directory.
rm -rf /tmp/opencode-discovery

# 5. Remove stray /tmp/*.json artifacts. -f tolerates an empty glob.
rm -f /tmp/*.json

printf "Reset complete.\n"
