## Context

`tools/test-ios.sh` ran the `all` lane when it got no argument, and it ran a complete lane when it got a lane with no filter. The rule to run tests by name existed only in the guides, so agents kept starting runs that take hours.

## Decisions

- The script enforces the rule. A guide alone did not stop the runs.
- `--full` is a visible flag, not an environment variable, so the command itself shows a complete run to the owner and to the next agent.
- `--full` can be in any argument position and takes no filters, so one command has one meaning.
- A filter names a class at least. A bare target such as `VeyrandiUITests` selects the complete lane, so it needs `--full` too.
- CI does not call this script, so CI lanes do not change.

## Risks

A script or document that still calls a lane with no filter now fails with exit status 2 and the usage text. The change updates the current callers; archived evidence keeps its historical commands.
