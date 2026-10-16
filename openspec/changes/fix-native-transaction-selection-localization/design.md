# Design

## Context

Transactions already uses Text.shell with Select or Done. The missing Select entry causes English fallback. See proposal.md for the observed defect.

## Decisions

Add one manual English/Russian catalog entry, using Выбрать for the action. Keep the existing Done translation and native selection state. Do not substitute a localized literal or a host-app resource lookup.

The public portable boundary is Localizer with explicit English and Russian locales. Observe its expected red before adding the entry, then run the same warnings-as-errors command for green. The actual native regression enters and leaves selection using the same identified button in both supported interface languages. Keep the existing full rotation, toolbar, keyboard and largest-text checks.

## Risks and checks

A translated action can be present in source but absent from the installed package bundle. Require the native label and exact unchanged button identity, both selected-mode labels and restored normal mode. Inspect the resulting native captures. Keep synthetic account names unchanged.
