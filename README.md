# Skills

A collection of sorrycc's agent skills, adapted for Hermes Agent. Upstream: [sorrycc/skills](https://github.com/sorrycc/skills).

## Install

Add the `skills/` directory of a checkout to a Hermes profile's `skills.external_dirs` in `config.yaml`, then run `hermes skills list` to confirm that the skills load. Each skill is also available as `/<name>`.

## Skills

| Skill | Description |
|-------|-------------|
| [ambition](skills/ambition/SKILL.md) | Use to deepen a task with a higher bar and rewrite prompts. |
| [create-skill](skills/create-skill/SKILL.md) | Use to scaffold a new Hermes skill directory and SKILL.md. |
| [eval-skill](skills/eval-skill/SKILL.md) | Use to eval a skill with blind runs and cross-family judges. |
| [frontend-rails](skills/frontend-rails/SKILL.md) | Use to build or polish a frontend page with browser gating. [Demo](https://sorrycc.github.io/frontend-rails/examples/) |
| [go-better](skills/go-better/SKILL.md) | Use to polish a repo's worst friction via parallel agents. |
| [go-faster](skills/go-faster/SKILL.md) | Use to make an app 10-100x faster, proven by benchmarks. |
| [prune-complexity](skills/prune-complexity/SKILL.md) | Use to cut accidental complexity 3-10x with strict types. |
| [prune-dead](skills/prune-dead/SKILL.md) | Use to delete dead code with no live path from entry points. |
| [prune-tests](skills/prune-tests/SKILL.md) | Use to prune redundant tests using a mutant kill matrix. |

## License

MIT — see [LICENSE](LICENSE).
