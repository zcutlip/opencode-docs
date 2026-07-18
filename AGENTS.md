# Project: OpenCode Docs

## Mandatory

After reading this document, confirm to the user you read it with a 1-2 sentence summary.

## Overview
Provides offline documentation for the OpenCode agent harness. Gap documentation covers aspects of OpenCode that aren't described in official docs or where the docs are incorrect. When users run `/oc-docs <topic>`, gap documentation is transparently merged with any official content — they don't need to know it exists.

Documenation layout
```
./docs       <--official documentation
├── errata/  <--gap documentation
```

### How Gap Documentation Resolves

The `/oc-docs` command transparently merges gap documentation with official content:

- When you run `/oc-docs <topic>`, the helper script checks both `docs/<topic>.md` and `docs/errata/<topic>.md`
- If both exist, official content is shown first, followed by a separator header, then the supplementary gap documentation
- If only gap documentation exists (no official doc), it displays with a header noting it's supplementary content
- Topic listings show official docs first, then gap-only topics as "Additional topics"

Users don't need to know gap documentation exists — they simply get the complete picture when using `/oc-docs`.

## Recurring Issues

### Directory Access and Creation

**Never** use `mkdir` inside a bash command, even guarded by `test -d` or `||`.
- This causes a permission prompt unconditionally

**Instead:**
- **To create files:** Use the `Edit` tool with the full path. It implicitly creates missing parent directories without a bash permission prompt.
- **To create standalone directories:**
    - First run `test -d <path> && echo 'EXISTS!!` (read-only, no prompt).
    - Check the exit code: `0` means exists, non-zero means doesn't exist.
    - **Only if exit code is non-zero** (directory doesn't exist), attempt `mkdir -p <path>`.

### `cat` Command

On macOS, the `cat` command does not have a `-A` option. Do not ask or attempt to use it.
