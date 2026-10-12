# Design

## Decisions

Export each selected folder from the local upstream clone with `git archive` at
the full revision. The revision is the upstream `main` head on GitHub. Place each
folder at `.agents/skills/<name>`, where `<name>` is the frontmatter `name`.
The verifier requires this flat layout. Keep `.claude/skills` as the existing
relative discovery link.

Keep upstream content, with one recorded exception. Delete the `allowed-tools`
frontmatter line in `ux-writing`, `typography`, `sf-symbols`,
`foundation-models`, `widget-generator`, and `fitness-functions`. `AGENTS.md`
keeps permission settings under the user's control, and project skills allow
only scoped commands. Repeat this step after each upstream update.

The upstream root license applies to the whole repository, so copy it into each
folder. Generate the file and tree hashes in `skills-lock.json` with the rules in
`docs/skills.md`. The lock `source.path` gives the nested upstream folder.

The project documents own product decisions. `docs/skills.md` maps each skill
to its owners: DESIGN.md wording and widget rules, the typography and iconography
documents, the automation and AI feature files, the module contracts, and the
privacy skill. The widget skill stores shared data in App Group `UserDefaults`.
The Foundation Models skill describes Private Cloud Compute and third-party
models. The routes forbid these paths without the owning privacy and consent rules.

The skills name upstream skills that are not installed. The routes give the
project replacement. Some text states that iOS 27 is the default target. The
deployment target is iOS 26.0, so the existing `#available` rule applies.

## Validation

Verify resources, licenses, names, hashes, and the discovery link with the
existing verifier. Run the integrity tests and the repository gate.

This is a vendoring and documentation change. Production TDD does not apply;
the existing integrity regression tests exercise the unchanged public verifier.
