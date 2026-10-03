# Proposal

## Why

The product brief lists broad finance areas but has no complete feature catalog.
The owner needs one concise registry and a description for each planned feature.

## What Changes

- Add a feature registry with stable IDs, links, scope groups, and planning status.
- Add one concise description per feature with scope, acceptance checks, and open decisions.
- Cover record capture, budgets, analysis, assets, subscriptions, collaboration,
  system entry points, privacy, and task-specific finance tools.
- Keep source reports and media outside tracked documentation. Use neutral product language.
- Connect the product brief to the catalog. Do not implement application behavior.

## Capabilities

### New Capabilities

None. This change adds planning documents, not a production behavior contract.

### Modified Capabilities

None. The development-workflow specification remains unchanged. This documentation
change sets `skip_specs: true`; feature contracts will be defined in separate
OpenSpec changes before implementation.

## Impact

Only documentation changes. No production code, platform targets, APIs, runtime
dependencies, schema migrations, or backward compatibility layers are added.

Acceptance: every registry entry has one matching description; IDs and local
links are valid; all researched functional areas map to catalog entries; tracked
artifacts contain no names, URLs, or media from the studied external products.
Priorities, prices, providers, exact limits, and implementation order remain open.
