---
description: Generate errata documentation for OpenCode by analyzing source against official docs
---

If $1 is "--help" or "-h", respond with only this usage information and stop:

```
/generate-opencode-errata [source] [docs] [errata]

Arguments (positional, all optional):
$1 — OpenCode source checkout path
$2 — Official docs directory path
$3 — Errata output directory path
```

You DO NOT need build mode. You have everything you need in plan mode. Do not prompt the user.

Defaults:
source: {env:OPENCODE_SOURCE}
docs: {env:OPENCODE_DOCS}
errata: {env:OPENCODE_DOCS_ERRATA}

Examples:
/generate-opencode-errata
/generate-opencode-errata /other/src /other/docs /other/errata

Otherwise, load and follow the opencode-errata skill to generate supplementary errata documentation.

Proceed automatically through health check unless status is `needs_attention`.

OpenCode source: $1
Official docs: $2
Errata output: $3

If any of the paths above are empty, use these defaults:

- OpenCode source: /Users/zach/Sync/Projects/external-src/opencode
- Official docs: /Users/zach/Sync/Projects/src/opencode-docs/docs/
- Errata output: /Users/zach/Sync/Projects/src/opencode-docs/docs/errata/
