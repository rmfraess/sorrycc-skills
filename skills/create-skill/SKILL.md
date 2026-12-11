---
name: create-skill
description: Use to scaffold a new Hermes skill directory and SKILL.md.
disable-model-invocation: true
argument-hint: '[project|path] [skill description...]'
---

Create a new Hermes Agent skill for the user from the instruction passed with this invocation.

If `writing-great-hermes-skills` or `writing-for-agents` is available, load it with `skill_view` and follow its rubric.

## Instructions

1. **Determine save location and write path**: Check the first argument token(s).
   - `project` → write to `./.hermes/skills/<skill-name>/SKILL.md` (or `./.agents/skills/<skill-name>/SKILL.md`) with `write_file`. Remind the user that project-local skills load only after `hermes skills trust` adds the repo root to `skills.trusted_project_dirs`.
   - Explicit repo or collection path → write the canonical `<path>/<skill-name>/SKILL.md` with `write_file`. Never use `skill_manage` for repo-owned or external collection skills.
   - Otherwise (default, active profile user-local) → create via `skill_manage(action="create", name=..., category=..., content=...)`, which writes into the active profile's `$HERMES_HOME/skills/` (or configured `skills.create_dir`).

   The **slash command** (`/<slug>`) comes from frontmatter `name` (defaulting to the directory name). A collision with a core Hermes command falls back to `/skill <name>`.

2. **Design invocation for Hermes**:
   - Every enabled Hermes skill is indexed by `name` and `description` and automatically exposed as `/<name>`.
   - Hermes does not enforce foreign explicit-only flags such as `disable-model-invocation: true`. Keep discovery narrow by writing a sharp, trigger-first description instead.

3. **Gather information** (use the user's instruction if provided, otherwise ask):
   - Skill name (lowercase kebab-case, ≤64 chars, matching directory name)
   - Description (the discovery contract — see rule below)
   - Body / instructions and checkable completion criteria
   - Any optional Hermes frontmatter actually needed (see [reference.md](reference.md))

   **`description` decides prompt-index discovery.** Write one trigger-first sentence, period-terminated, **≤60 characters** (Hermes clips longer descriptions at a word boundary in the prompt index; `skill_manage(action="create")` enforces the index budget; frontmatter hard cap is 1,024 chars).

4. **Create the skill directory and `SKILL.md`.** `name` and `description` are required. Minimal frontmatter:
   ```yaml
   ---
   name: <skill-name>
   description: Use when <trigger>. <behavior>.
   # platforms: [linux, macos, windows]
   # environments: [docker, kanban]
   # requires_apps: [app-slug]
   # deps: [cli-package]
   # metadata:
   #   hermes:
   #     tags: [tag1, tag2]
   #     related_skills: [other-skill]
   ---
   ```
   For the full Hermes field set (`metadata.hermes.config`, readiness fields), template variables, inline shell preprocessing, and companion-file layout, see [reference.md](reference.md) (`skill_view(name="create-skill", file_path="reference.md")`).

5. **Keep the body lean.** Say WHAT to do and when each step is complete. Move large reference docs, templates, assets, and scripts into `references/`, `templates/`, `assets/`, or `scripts/` and point to each explicitly so `skill_view(name, file_path=...)` can load it on demand. Reference bundled scripts via `${HERMES_SKILL_DIR}/scripts/foo.sh` (expanded when `skills.template_vars` is enabled), never a hardcoded profile path.

6. **Verify after creating**:
   - Read back with `skill_view(name)` and check `hermes skills list`.
   - Run `/reload skills` to refresh slash commands in an active session, then test `/<skill-name>`.
   - Test natural-language discovery in a **fresh session** (the prompt skill index is cached for the life of a conversation).

## Important

Propose the complete `SKILL.md` draft and the exact save path first. Create the directory and write the files only after the user confirms. If the skill's intent, name, or scope is unclear, ask before drafting.
