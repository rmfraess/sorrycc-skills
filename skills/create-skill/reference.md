# Skill authoring reference

Companion to `SKILL.md`. Load this only when you need the full Hermes frontmatter set, template variables, inline shell preprocessing, or packaging layout.

## Frontmatter fields

`name` and `description` are required; all other fields are optional.

| Field | Purpose |
|---|---|
| `name` | Lowercase kebab-case skill identifier (≤64 chars), matching the directory name. Exposed automatically as `/<slug>` (or `/skill <name>` on built-in collision). |
| `description` | Agent-facing discovery contract. One trigger-first, period-terminated sentence, ≤60 chars for the default prompt index (`skills.index_desc_limit`, hard frontmatter cap 1,024 chars). |
| `platforms` | Hard OS gate (`linux`, `macos`, `windows`). Absent = all platforms. |
| `environments` | Offer-time relevance gate (`docker`, `kanban`, `s6`). Explicit loads still work. |
| `requires_apps` | Offer-time gate requiring registered app declarations to be available. |
| `deps` | `pm` tool dependencies ensured when the skill loads. |
| `required_environment_variables` | Env vars checked/captured on load before execution. |
| `required_credential_files` | Host credential files checked/registered on load. |
| `metadata.hermes.tags` | Discovery tags for catalog search. |
| `metadata.hermes.related_skills` | Sibling or companion skill names. |
| `metadata.hermes.config` | Logical `skills.config.<key>` declarations (`key`, `description`, optional `default`, `prompt`) injected into the skill message. |

## Invocation behavior

- Every enabled skill is indexed by `name` + `description` and exposed as `/<name>`.
- Foreign manual-only fields (`disable-model-invocation: true`, `user-invocable: false`) are ignored by Hermes; control auto-discovery with a narrow description instead.
- Other skills and the model load a skill via `skill_view(name)` or its support files via `skill_view(name, file_path=...)`.
- Slash invocation appends any trailing text as `User instruction: <text>` rather than substituting `$ARGUMENTS`.

## Template variables

Expanded in `SKILL.md` when `skills.template_vars` is enabled (on by default; unexpanded in linked companion files):

| Variable | Meaning |
|---|---|
| `${HERMES_SKILL_DIR}` | Absolute path to the skill directory — reference bundled scripts regardless of cwd. |
| `${HERMES_SESSION_ID}` | Current session ID (left literal when no session ID is bound). |

## Inline shell preprocessing

`` !`<command>` `` runs a single-line shell command with the skill directory as cwd *before* the body reaches the model (capped at 4,000 chars of output):

- **Off by default:** runs only when `skills.inline_shell: true` is configured and never on community-trust hub skills.
- Prefer explicit tool commands in the body unless preprocessing is specifically configured and needed.

## Companion files

Put large reference docs, reusable templates, static assets, and executable scripts in the standard support directories:

```text
my-skill/
├── SKILL.md           # overview, ordered steps, pointers
├── references/        # branch-specific markdown loaded via skill_view
├── templates/         # reusable output templates
├── assets/            # static files
└── scripts/helper.py  # executed via ${HERMES_SKILL_DIR}/scripts/helper.py
```

Point explicitly to every companion file in `SKILL.md` so the agent knows when to load it and direct URL installs include it. `skill_view(name, file_path=...)` rejects `..` traversal; reference sibling skills by name rather than `../sibling/...`.

## Save locations and precedence

| Tier | Path | Notes |
|---|---|---|
| Project (highest) | `./.hermes/skills/<name>/SKILL.md` or `./.agents/skills/<name>/SKILL.md` | Loads only when the Git root is trusted (`hermes skills trust`). |
| Local profile | `$HERMES_HOME/skills/[<category>/]<name>/SKILL.md` | Default target for `skill_manage(action="create")`. |
| Custom create dir | Configured `skills.create_dir` | Overrides default write target for `skill_manage`. |
| External (lowest) | Configured `skills.external_dirs` | Shared read-only collections; edit in their canonical source repo. |

Precedence on a name clash: **trusted project > local profile > `skills.create_dir` > `skills.external_dirs`**. Same-tier collisions refuse to guess and require a path-qualified load name.

## Testing

1. Call `skill_view(name)` to verify parsing, rendered `${HERMES_SKILL_DIR}`, and `linked_files`.
2. Run `hermes skills list` to confirm discovery in the target profile.
3. Run `/reload skills` to refresh slash dispatch in a live session, then test `/<name>`.
4. Verify natural-language discovery in a **fresh session** — the prompt skill index is cached for the conversation and `/reload skills` does not rebuild it.
