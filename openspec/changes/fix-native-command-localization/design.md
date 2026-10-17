# Design

## Context

The existing `Text.shell` helper reads the package catalog. The earlier isolated source lacked ten literal keys used by Analysis, notifications, Capital forms, export, cash flow and cash-budget allocation. Current Main lacks nine; its From date translation is already valid. The canonical contract requires English and Russian package strings.

## Goals / Non-Goals

**Goals:** Resolve the ten specified keys with existing localization APIs and preserve every unrelated entry.

**Non-Goals:** Change English source labels, native view structure, command semantics, permissions, deadlines, or locale selection. Native geometry qualification remains separate.

## Decisions

Use one parameterized `ShellCatalogTests.nativeCommandsResolveInBothLanguages` family with independent English and Russian expected values from the delta. Each argument checks both locales through `Localizer`; no private catalog implementation is substituted. An absent entry must produce the expected Russian assertion failure before the catalog is changed.

Add only the missing manually extracted entries with translated string units and concise comments. Existing wording uses «исходный» for original operations and «операция» for financial records; the proposed translations follow those terms. Preserve the original JSON values and formatting for all existing entries, including Data, Select, Done and From date. No runtime fallback or duplicate localization path is needed.

The gated test driver observes exactly ten named Russian expectation failures, then constructs and atomically publishes the catalog additions in its isolated clone. The identical warnings-as-errors command must pass all ten arguments. Setup and compiler failures do not authorize publication. Source guards, owned child cancellation and a final source check preserve the bounded run.

## Risks / Trade-offs

- Russian labels can be longer → retain native geometry as a separate verification gap; public string resolution does not establish clipping or hit targets.
- Concurrent catalog work can overlap → deliver a guarded handoff and require preimage equality before integration.
- Existing pre-release rules apply → no stored-format or compatibility change is involved.

## Current composition decision

The isolated ten-entry run preserves its original observed source. Newer Main already has a valid manual From date entry with Russian “Начальная дата”. Preserve that entry, all151 foreign added keys and the newer in progress value. Integrate only the other nine missing entries. The integration-only public expectation follows the current From date contract; rerun the same public family on the composed source. Do not substitute the stale whole catalog.
