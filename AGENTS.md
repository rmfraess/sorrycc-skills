# Skills repo

This is `rmfraess/sorrycc-skills`, a Hermes Agent adaptation of `sorrycc/skills`.

Every skill in `skills/*/SKILL.md` uses the same frontmatter shape:

- `disable-model-invocation: true` (kept for upstream Claude Code compatibility; Hermes ignores it)
- `description`: one unquoted, trigger-first sentence starting with `Use to`, ending in a period, at most 60 characters (the Hermes skill-index width)

Reference bundled files with `${HERMES_SKILL_DIR}`, start subagents with `delegate_task`, and load companion files with `skill_view(name, file_path=...)`.

When adding or changing a skill, update its row in `README.md` to the same description.
