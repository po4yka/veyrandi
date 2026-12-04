## Checks

- `./tools/openspec.sh validate open-app-icon-artwork --strict --no-interactive`: the change is valid.
- `git diff --check`: no output.
- The link of the decision log entry goes to the `System surfaces` heading of section 3, which holds the owner decision.
- `npm run spec:check` after the archive, with OpenSpec 2.1.1: passed (60 items and 335 archived items, 0 blocking issues).
- `python3 -m unittest tools.tests.test_repository_rules.RepositoryRuleTests.test_document_links`: failed with 18 links, all in `docs/research/swift-code-review-2026-10-07.md`. No link of this change is in the list.

## Gaps

- Documentation only. No build and no Simulator test ran, because the installed icon document, `project.yml`, and the code did not change.
- The scenario "Replace the selected artwork" has no observation yet. The change that installs a new icon must check it.
