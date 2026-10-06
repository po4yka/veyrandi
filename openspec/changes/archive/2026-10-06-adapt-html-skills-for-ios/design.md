# Design

## Context

See `proposal.md` for motivation. The repository already has six pinned HTML
skills, a project-authored screen adapter, a shared discovery link, native
prototype skills, and proportional validation rules. The app deployment target
is iOS 26; the accepted visual reference is iOS 27. These are separate decisions.

## Goals / Non-Goals

**Goals:** Keep one project layer that routes HTML work and makes a native handoff
actionable through existing OpenSpec and test procedures.

**Non-Goals:** App changes, a new test runner, new targets, production dependencies,
changed design decisions, and modifications to the upstream skills.

## Decisions

- Extend `ios-html-mockup` with two references: `native-component-map.md` for
  component and adaptive behavior choices, and `native-handoff.md` for financial
  scenarios, test selection, and the handoff form. Conditional links keep the
  entry point short. Forking six skills would duplicate project rules and complicate updates.
- Keep financial contracts, design tokens, and test commands in their current
  owner documents. References use links and worked presentation examples, not a
  second calculation engine or another global policy.
- Use fixed device geometry for comparable renders and available window size for
  adaptive decisions. Native state owns selection and drafts; resizing and
  prototype review controls cannot imply a financial command.
- Map each selected scenario to its public boundary: exact rules in unit tests,
  actions and states in UI tests, durable effects across relaunch in e2e tests,
  and stable approved appearance in screenshot comparisons. Proposed coverage
  is not observed test evidence. `docs/testing.md` owns local lane selection.
- Refresh hashes only for the local adapter. Use the existing integrity verifier
  and shared Claude discovery link. Its isolated tests must copy the new linked
  owner documents. No new executable behavior is required.

## Risks / Trade-offs

- HTML cannot reproduce system interaction or glass rendering → route decisions
  that depend on them to the existing native prototype workflow.
- Examples may drift from finance contracts → name sources and recheck the selected
  amounts, date/rate basis, and state when preparing each artifact.
- Instruction changes do not prove model compliance → dry-run representative
  routing and handoff cases and record limitations. No app behavior changes;
  production TDD is not applicable.

## Validation

Validate the change strictly before applying the workflow. Review links, inspect
the adapter's discovery and provenance, and run `./tools/check.sh`. Exercise
screen, native-decision, and technical-artifact routes through bounded instruction
dry runs. Preserve unrelated `.omc/` output. Record exact results in `evidence.md`,
complete tasks, archive only this change, and validate the resulting specs.
