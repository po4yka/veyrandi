# Design

## Vendored and generated skills

`docs/skills.md` allows recorded local changes to vendored skills. Each correction stays in the vendored file, so an agent that reads only the skill reads the project rule. The section "Local audit corrections" in `docs/skills.md` lists each change and keeps the upstream update rule: keep a correction only when upstream has not fixed it. The lock keeps the upstream revision and records the new hashes.

The generated OpenSpec skills and commands get the same treatment. A regeneration with `openspec update` overwrites them, so `docs/skills.md` lists the changes to reapply.

## Routing

The `html` skill stays the only implicit HTML router. The HTML specialists and `design-artifact` set `disable-model-invocation: true`, so Claude Code does not select them from a description. The router reads them as files. Veyrandi app screens route to `ios-html-mockup` before any generic HTML skill.

## Verifier

`tools/verify-skills.py` adds the six `/opsx` command files to the lock (`commands_sha256`). A changed or missing command fails the check. TDD applies to this tool change: the regression test fails before the verifier change and passes after it.

## Limits

The owner resolved the `ios-app-icons` license finding: the skill was purchased with the right to modify and redistribute it, so the lock records `LicenseRef-Waterlemon-Purchase` instead of `NOASSERTION`. The general rule that an archive with unstated terms records `NOASSERTION` stays. Low findings are out of scope.
