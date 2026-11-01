# Tasks

## 1. Categories and tags

- [x] 1.1 Observe a native UI red for the missing Categories and tags route.
- [x] 1.2 Implement durable category/tag management and validate creation, edit, archive, scope, failed-save and restart through public tests and the native journey; commit the completed slice.

## 2. Payees and rules

- [x] 2.1 Observe a behavior red for native rule management and new-draft rule suggestions.
- [x] 2.2 Implement durable payees/rules and conflict-safe new-draft use; validate positive, archive, conflict and unchanged-history scenarios; commit the completed slice.

## 3. Templates

- [x] 3.1 Observe a behavior red for durable reusable templates opening unsaved drafts.
- [x] 3.2 Implement template management and reuse; validate restart, fresh identities and no financial effect before Save; commit the completed slice.

## 4. Scoped Settings

- [x] 4.1 Observe a native UI red for scope groups and detail navigation.
- [x] 4.2 Implement scoped Settings using existing working preferences and data routes; validate Back, hidden mode, EN/RU and larger text; commit the completed slice.

## 5. Integration

- [x] 5.1 Run strict OpenSpec and the targeted catalog package and native checks the user approved on 2026-11-01 instead of the repository check, semantic analysis and full gate; inspect native renders and the final diff, record actual outcomes.
- [x] 5.2 Reveal failed entry saves in the shared manual/template form; verify complete feedback, explicit discard, unchanged cash and restart at normal and larger text sizes in EN/RU and on iPad; commit the fix.
- [x] 5.3 Keep the core reveal drag usable in the full-screen Settings host: accept a scroll container through its hittable visible buttons or switches when the container itself reports not hittable, and shorten the drag from the first free box when no free box allows the full distance. Keep the covered-root exclusion and fail closed without a free box. When no free box exists at all, as when rows tile the viewport, use one fast press-and-drag that may start on a row (user decision 2026-11-01); the slow drag stays for every other pass. Accept hittable cells as well, for a review Form with text-only rows.
