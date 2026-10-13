# Product design documentation approach

## Context

See proposal.md. The owner's interview decisions are the source for DESIGN.md.
Existing feature, journey, statistical, AI, and sharing documents own their
respective planned contracts.

## Decisions

- Keep one root design baseline with a table of confirmed owner choices.
- Mark designer-selected layout, palette, and presentation details as defaults.
- Define visible interactions, recovery states, accessibility, and future
  acceptance flows without claiming implemented finance behavior.
- Link existing contracts instead of duplicating formulas, providers, or roles.
- Keep reference-product provenance and media in ignored local output.
- Handle the separately authorized identity implementation in the
  standardize-product-identity change. This change remains documentation only.

## Validation

Compare the document with every interview decision, check local links and
reference-product absence, review scope and source ownership, validate the
OpenSpec artifacts, and run the repository gate. TDD is not applicable here;
public identity behavior has its own red/green evidence in the identity change.

## Limits

No mockup or planned financial screen is claimed as rendered or tested. Real
screen, spoken accessibility, performance, provider, and sharing acceptance
belongs to later bounded implementation changes. Keep the pre-release policy.
