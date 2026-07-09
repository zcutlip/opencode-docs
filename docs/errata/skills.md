# Skills Errata

This errata documents gaps in the official skills documentation: undocumented frontmatter fields, remote skill discovery mechanics (the `index.json` format), security behavior, and name resolution rules that affect how skills behave in practice.

---

## Undocumented Frontmatter Field: `slash`

The `SKILL.md` frontmatter supports a `slash` boolean field not listed in the official docs. The docs (skills.md:34-38) list only `name`, `description`, `license`, `compatibility`, and `metadata` as recognized fields — `slash` is omitted entirely.

When set to `true`, the skill is eligible for invocation via slash commands. This field is parsed from frontmatter and stored in the skill's `Info` object:

```yaml
---
name: git-release
description: Create consistent releases and changelogs
slash: true
---
```

The field is optional and defaults to `undefined` (equivalent to `false`).

(source: packages/core/src/skill.ts:35, packages/core/src/skill.ts:97)
(searched: skills.md, custom-tools.md — not found in any)

---

## Undocumented: Remote Skill Index Format (`index.json`)

The `skills.urls` config option (documented in errata/config.md:52-74) accepts an array of URLs for remote skill sources, but neither `skills.md` nor `custom-tools.md` describe the required server-side file format.

When OpenCode fetches from a remote URL, it appends `index.json` and expects this schema:

```json
{
  "skills": [
    {
      "name": "my-skill",
      "files": ["SKILL.md", "reference.md"]
    }
  ]
}
```

Each entry specifies:
- **`name`** — Skill name, validated against the same naming rules as local skills (lowercase alphanumeric with hyphens).
- **`files`** — Array of file paths relative to the skill's directory on the remote server. Must include at least `SKILL.md` or a file matching `<name>.md`, otherwise the skill is skipped (discovery.ts:110-114).

Files are downloaded into a local cache at `~/.cache/opencode/skills/<hash>/<name>/`, where `<hash>` is `Bun.hash()` of the base URL (discovery.ts:107). If `SKILL.md` or `<name>.md` is not present after download, the skill directory is discarded (discovery.ts:151-154).

**If `index.json` is not found** at the remote URL, the entire pull silently returns an empty array — no error is surfaced to the user (discovery.ts:101-105).

(source: packages/core/src/skill/discovery.ts:53-60, packages/core/src/skill/discovery.ts:82-89, packages/core/src/skill/discovery.ts:93-104, packages/core/src/skill/discovery.ts:107)

---

## Undocumented: Remote Skill Security Checks

When resolving remote skills, OpenCode applies two layers of path validation not mentioned in the official docs.

**Name validation (`isSafeSegment`)** — Each skill name is checked to reject path traversal attempts:

```typescript
value !== "."
value !== ".."
!value.includes("/")
!value.includes("\\")
!value.includes("\0")
```

Names failing these checks are silently skipped (discovery.ts:110-111).

**File path validation (`isSafeRelativePath`)** — Each file in a skill's `files` array is checked:

```typescript
!value.includes("\\")
!value.includes("\0")
!value.includes("?")
!value.includes("#")
!URL.canParse(value)
!path.posix.isAbsolute(value)
!path.win32.isAbsolute(value)
```

Each segment is also decoded from URI encoding and validated. Any file failing these checks causes the entire skill to be skipped (discovery.ts:124-142).

Additionally, path containment is enforced:
- All skill files must resolve within the skill's cache root directory (discovery.ts:118, 134)
- All file URLs must share the same origin as the source URL (discovery.ts:131)

(source: packages/core/src/skill/discovery.ts:13-22, packages/core/src/skill/discovery.ts:24-51, packages/core/src/skill/discovery.ts:110-111, packages/core/src/skill/discovery.ts:118, packages/core/src/skill/discovery.ts:131, packages/core/src/skill/discovery.ts:134)

---

## Undocumented: Skill Name Resolution from Filename

Official docs (skills.md:46-52) state the `name` field is required in frontmatter, but the source reveals a fallback when it's omitted.

When a `SKILL.md` (or any `.md` file in the skill directory) has no `name` in its frontmatter, OpenCode derives the name from the file's basename — **but only if the file is directly in the skill directory, not in a subdirectory** (skill.ts:87-92):

```typescript
const name =
  frontmatter.name !== undefined
    ? frontmatter.name
    : path.dirname(filepath) === directory
      ? path.basename(filepath, ".md")
      : undefined
```

This means a file `my-skill/instructions.md` with no frontmatter name would be silently skipped because `path.dirname(filepath)` equals the skill directory for files at the root but not in subdirectories.

(Source: packages/core/src/skill.ts:87-92)

---

## Behavioral Notes

### Skills Without Descriptions Are Excluded

The `SkillGuidance` service filters out any skill whose `description` is `undefined` when building the `<available_skills>` list presented to the agent (guidance.ts:53). Even if a skill exists and is permitted, it won't appear in the agent's available skills unless it has a description in frontmatter.

This matters because the docs (skills.md:35) describe `description` as "required" but don't explain the consequence of omitting it — the skill is not just poorly described, it's invisible.

(source: packages/core/src/skill/guidance.ts:53)

### Skills Sorted Alphabetically in Guidance

Available skills are sorted alphabetically by name using `localeCompare` before being presented to the agent (guidance.ts:55). This is not documented anywhere and affects which skills an agent sees first.

(source: packages/core/src/skill/guidance.ts:55)

### File Listing Limited to 10 Files

When the skill tool loads a skill whose main file is `SKILL.md`, it lists sibling files in the same directory — but caps this list at 10 files (tool/skill.ts:13, 88). The docs show the `<skill_files>` XML block in the tool output description but don't mention this limit or that files beyond the limit are silently excluded.

(source: packages/core/src/tool/skill.ts:13, packages/core/src/tool/skill.ts:84-89)

### Silent Fallback When Guidance Is Unavailable

If there is no active agent or the `"skill": "*"` permission is set to `"deny"`, the `SkillGuidance` service returns an empty context (guidance.ts:47-50). The `<available_skills>` section is omitted from the system prompt without warning. This is a different mechanism from the per-skill `deny` documented in skills.md:128-131.

(source: packages/core/src/skill/guidance.ts:47, packages/core/src/skill/guidance.ts:49-50)
