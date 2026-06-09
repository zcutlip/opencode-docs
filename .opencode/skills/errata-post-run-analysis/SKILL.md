---
name: errata-post-run-analysis
description: Analyzes an errata generation run for technical and content issues. Produces two problem reports after the opencode-errata skill completes.
---

# Errata Post-Run Analysis

Run after the opencode-errata skill's verification phase. Produces technical-issues.md and content-issues.md in the project root.

## Inputs

- `docs/errata/verification/*.md` — verification reports from errata-verifier subagents
- Past errata-writer subagent sessions (access via `session_list` / `session_read`)
  - *DO NOT DELEGATE* session inspection to subagents. Explore agents do not have `session_list` or `session_read` — when told to use these, they interpret tool names as file paths and search wrong directories (e.g., `~/.opencode-docs/`). Call `session_list` and `session_read` yourself.
- Delegation is fine for:
- `docs/errata/*.md` — the errata files themselves
- `/tmp/opencode-discovery/health-check.json` — discovery health check

## Technical Issues Report → `technical-issues.md`

Step 1: Inspect errata-writer **subagent sessions** for these problem types:

| Problem | Signatures |
|---------|-----------|
| Script creation | New .sh/.py/.ts files created (not the discovery scripts) |
| Raw python | `python3 -c` or shell wrappers containing inline Python |
| Interpreter prefix | `python3 /path/to/script.py` instead of running script directly |
| Large JSON paralysis | Discovery JSON >100KB, subagent returned empty or created scripts |
| Permission loops | Same command rejected 2+ times without modification |
| Empty/hung results | Subagent returned empty, timed out, or produced no .md output |

Step 2: Read all **verification reports** in `docs/errata/verification/`. For each ❌ or ⚠️:

- If the issue was due to a deficiency in the opencode-errata skill or its scripts, document those shorcomings here.
- Examples:
  - "Discovery JSON Had Incorrect Paths — Writer Correctly Used Source"
  - "Tools/ and Themes/ Not in Discovery JSON Subdirectories Array"
  - "the writer went beyond the (incorrect) discovery data and read the actual source"

These should reported as technical issues so I can address them in the skill & scripts.

For each finding: severity (High/Medium/Low), affected topic, root cause, fix applied, remaining gaps.

**Severity rubric**: High = blocked progress/required retry. Medium = wasted turns/degraded output. Low = minor inefficiency.

End with a summary table and a remaining-gaps checklist.

## Content Issues Report → `content-issues.md`

Read all **verification reports** in `docs/errata/verification/`. For each ❌ or ⚠️:

1. **What the errata claimed** vs **what's true** (quote both)
2. **Severity** (High/Medium/Low) — High = completely wrong claim that misleads users
3. **Fix applied** (or "not yet fixed")
4. **Root cause lesson** — why did the errata-writer get this wrong?

Categorize findings into:

| Category | Covers |
|----------|--------|
| Fabricated Details | Claimed things not in discovery JSON or source |
| False "Not Found" Claims | Said something doesn't exist when it does |
| Type/Structural Errors | Wrong types, counts, names |
| Overstatements | "entirely undocumented" when partially covered, overstated capabilities |
| Incorrect Behavioral Claims | Wrong loading order, false distinctions between flags, features claimed working that aren't |
| Already-Documented Claims | Marked as "undocumented" when docs already cover it |

End with: summary statistics table, root cause patterns, recommended improvements.

## Output Templates

Both files should have:

```
# Title

**Date**: [run date]
**Context**: Errata skill run covering [N] topics against OpenCode source

---

[Findings]
```

Use the May 2026 run's reports as reference examples. Each issue gets Claim/Reality/Severity/Fix applied/Lesson blocks.

## Post-Creation

After writing both reports, verify they exist with `wc -l` (both should be >50 lines).
