# Skills Errata

This errata documents gaps in the official skills documentation: undocumented config fields for skill sources, the `slash` frontmatter field, remote skill discovery mechanics and security behavior, skill name resolution rules, and corrections to documented behavior around descriptions and name validation.

---

## Undocumented Config Field: `skills`

The `opencode.json` config schema supports a `skills` field not documented in `skills.md` or `config.md`. It accepts an array of additional paths or URLs to discover skills from:

```json
{
  "skills": [
    "https://skills.example.com/releases",
    "./team-skills",
    "~/shared/skills"
  ]
}
```

Entries are processed as follows:

- **URLs** (must have `https:` or `http:` protocol) — Registered as a remote skill source. OpenCode fetches `index.json` from the URL and downloads listed skills into a local cache.
- **Absolute paths / paths starting with `~/`** — The `~/` prefix expands to the user's home directory, and the path is registered as a directory skill source.
- **Relative paths** — Resolved relative to the config file's own location.

(searched: skills.md, custom-tools.md — not found in any)

(source: packages/core/src/config.ts:90-92, packages/core/src/config/plugin/skill.ts:22, packages/core/src/config/plugin/skill.ts:34-38)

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

(searched: skills.md, custom-tools.md — not found in any)

(source: packages/core/src/skill.ts:36, packages/core/src/skill.ts:98)

---

## Undocumented: Remote Skill Index Format (`index.json`)

The `skills` config option accepts URLs for remote skill sources, but neither `skills.md` nor `custom-tools.md` describe the required server-side file format.

When OpenCode fetches from a remote URL, it appends `index.json` and expects this schema:

```json
{
  "skills": [
    {
      "name": "my-skill",
      "version": "1.0.0",
      "files": ["SKILL.md", "reference.md"]
    }
  ]
}
```

Each entry specifies:

- **`name`** — Skill name, validated against naming rules (lowercase alphanumeric with hyphens). Must pass `isSafeSegment` checks to prevent path traversal.
- **`version`** — Optional version string. When present, enables atomic versioned updates (see below).
- **`files`** — Array of file paths relative to the skill's directory on the remote server. Must include at least `SKILL.md` or a file matching `<name>.md`, otherwise the skill is skipped (discovery.ts:119-121).

Files are downloaded into a local cache at `~/.cache/opencode/skills/<hash>/<name>/`, where `<hash>` is `Bun.hash()` of the base URL (discovery.ts:113). If `SKILL.md` or `<name>.md` is not present after download, the skill directory is discarded (discovery.ts:177-179).

**If `index.json` is not found** at the remote URL, the entire pull silently returns an empty array — no error is surfaced to the user (discovery.ts:103-110).

(source: packages/core/src/skill/discovery.ts:55-63, packages/core/src/skill/discovery.ts:101-110, packages/core/src/skill/discovery.ts:113, packages/core/src/skill/discovery.ts:119-121, packages/core/src/skill/discovery.ts:177-179)

---

## Undocumented: Remote Skill Versioning and Atomic Updates

When a skill in the `index.json` has a `version` field, OpenCode performs atomic versioned updates with rollback support:

1. Compares the remote version against a `.opencode-version` file in the cached skill directory (discovery.ts:155-159).
2. If versions match, only missing files are downloaded (incremental update) (discovery.ts:160-165).
3. If versions differ, a staging directory `root.tmp-<uuid>` is used for the new download (discovery.ts:166-167).
4. After all files download successfully, the old directory is renamed to `root.old-<uuid>`, and the staging directory takes its place (discovery.ts:183-192).
5. If any step fails, the old directory is restored — a full rollback (discovery.ts:186-189).

This means remote skill updates are crash-safe: a partial download or network failure won't corrupt the cached skill.

(source: packages/core/src/skill/discovery.ts:155-206)

---

## Undocumented: Remote Skill Security Checks

When resolving remote skills, OpenCode applies two layers of path validation not mentioned in the official docs.

**Name validation (`isSafeSegment`)** — Each skill name is checked to reject path traversal attempts (discovery.ts:15-23):

```typescript
value !== "."
value !== ".."
!value.includes("/")
!value.includes("\\")
!value.includes("\0")
```

Names failing these checks are silently skipped (discovery.ts:116-118).

**File path validation (`isSafeRelativePath`)** — Each file in a skill's `files` array is checked (discovery.ts:26-53):

```typescript
!value.includes("\\")
!value.includes("\0")
!value.includes("?")
!value.includes("#")
!URL.canParse(value)
!path.posix.isAbsolute(value)
!path.win32.isAbsolute(value)
```

Each segment is also decoded from URI encoding and validated. Any file failing these checks causes the **entire skill** to be skipped (discovery.ts:131-151).

Additionally, path containment is enforced:
- All skill files must resolve within the skill's cache root directory (discovery.ts:124-126, 140-141)
- All file URLs must share the same origin as the source URL (discovery.ts:137-138)

(source: packages/core/src/skill/discovery.ts:15-53, packages/core/src/skill/discovery.ts:116-151)

---

## Undocumented: Skill Name Resolution from Filename

Official docs (skills.md:46-52) state the `name` field is required in frontmatter, but the source reveals a fallback when it's omitted.

When a `SKILL.md` (or any `.md` file in the skill directory) has no `name` in its frontmatter, OpenCode derives the name from the file's basename — **but only if the file is directly in the skill directory, not in a subdirectory** (skill.ts:88-93):

```typescript
const name =
  frontmatter.name !== undefined
    ? frontmatter.name
    : path.dirname(filepath) === directory
      ? path.basename(filepath, ".md")
      : undefined
if (!name) continue
```

This means a file `my-skill/instructions.md` with no frontmatter name would be silently skipped because `path.dirname(filepath)` equals the skill directory for files at the root but not in subdirectories.

(source: packages/core/src/skill.ts:88-93)

---

## Correction: `description` Not Strictly Required, But Invisible Without It

Official docs state `description` is "required" (skills.md:35) with a 1-1024 character length constraint (skills.md:64). However, the schema treats `description` as optional:

```typescript
const Frontmatter = Schema.Struct({
  name: Schema.String.pipe(Schema.optional),
  description: Schema.String.pipe(Schema.optional),  // not required
  slash: Schema.Boolean.pipe(Schema.optional),
})
```

The `SkillGuidance` service filters out any skill whose `description` is `undefined` when building the `<available_skills>` list presented to the agent (guidance.ts:54). Even if a skill exists and is permitted, it won't appear in the agent's available skills unless it has a description in frontmatter.

The practical effect: omitting the description doesn't cause an error, but the skill becomes **invisible to the agent** — it can never be loaded because the agent never sees it listed. The docs don't explain this consequence.

(source: packages/core/src/skill.ts:33-37, packages/core/src/skill/guidance.ts:54)

---

## Correction: Name Not Validated Against Directory Name

Official docs (skills.md:52) state the `name` must "Match the directory name that contains `SKILL.md`". This validation does not exist in the source.

When `name` is provided in frontmatter, it is used directly as the skill name with no check against the parent directory name (skill.ts:89-90). The directory-matching behavior only applies as a fallback when `name` is omitted from frontmatter, and even then it's the **filename** (minus `.md`) that's used, not the directory name.

For example, a file at `my-skill/SKILL.md` with frontmatter `name: totally-unrelated` would be registered as `totally-unrelated` with no error.

(source: packages/core/src/skill.ts:88-93)

---

## Behavioral Notes

### Skill Sorted Alphabetically in Guidance

Available skills are sorted alphabetically by name using `localeCompare` before being presented to the agent (guidance.ts:56). This is not documented anywhere and affects which skills an agent sees first.

(source: packages/core/src/skill/guidance.ts:56)

---

### Skill Caching During a Session

Loaded skills are cached per source key in an in-memory `Map<string, Info[]>` (skill.ts:109). This means that skill content is loaded once when first accessed and not re-read from disk or re-fetched during the same session. There is a `QUESTION(Dax)` comment in the source (skill.ts:107-108) about whether local sources should invalidate on filesystem watch events — this has not been implemented.

If a `SKILL.md` is modified on disk while OpenCode is running, the changes won't be reflected until the session is reloaded.

(source: packages/core/src/skill.ts:107-116)

---

### File Listing Limited to 10 Files

When the skill tool loads a skill whose main file is `SKILL.md`, it lists sibling files in the same directory — but caps this list at 10 files (tool/skill.ts:15, 86-90). The docs show the `<skill_files>` XML block in the tool output description but don't mention this limit or that files beyond the limit are silently excluded.

(source: packages/core/src/tool/skill.ts:15, packages/core/src/tool/skill.ts:86-90)

---

### Silent Fallback When Guidance Is Unavailable

If there is no active agent or the `"*"` skill permission is set to `"deny"`, the `SkillGuidance` service returns an empty context (guidance.ts:47-50). The `<available_skills>` section is omitted from the system prompt without warning. This is a different mechanism from the per-skill `deny` documented in skills.md:128-131 — a wildcard deny shuts down the entire guidance system rather than filtering individual skills.

(source: packages/core/src/skill/guidance.ts:47-51)

---

### Skill Names Deduplicate (Last-Wins)

Official docs troubleshooting (skills.md:216) say to "Ensure skill names are unique across all locations." While duplicate names are not an error, the behavior is intentional: when multiple sources define skills with the same name, the last one in source order wins (skill.ts:111-117). Later config files override earlier ones.

```typescript
const skills = new Map<string, Info>()
for (const source of state.get().sources) {
  // ...
  for (const skill of loaded) skills.set(skill.name, skill)
}
```

This means you can intentionally override a skill from a remote URL with a local skill of the same name.

(source: packages/core/src/skill.ts:111-118)
