---
paths:
  - App/NativeAppView.swift
  - Sources/VeyrandiUI/Shell
---
# adaptive-shell-runtime Specification

## Purpose
The native shell keeps one adaptive navigation container with its five destinations and their own state on iPhone and iPad, and it updates its views without a SwiftUI state-update runtime warning.

## Requirements

### Requirement: Native adaptive navigation has a stable update lifecycle

The shell SHALL keep one native sidebar-adaptable container and its five destinations across changes in width and orientation. It SHALL retain native sidebar navigation on iPad and independent destination state. Real account acceptance and submitted Search SHALL complete without a SwiftUI state-update runtime warning.

#### Scenario: Accepted account reaches native destinations

- **WHEN** a person creates the first account through native setup
- **THEN** the real Overview opens
- **AND** all five destinations remain available through the native container
- **AND** iPad sidebar navigation remains available in portrait and landscape
- **AND** selecting a destination and changing orientation retains its state
- **AND** the SDK result contains no state-update runtime warning

#### Scenario: Largest Russian submitted Search retains its journey

- **WHEN** a person submits the localized exact-value query in Transactions with the largest Russian text size
- **THEN** the exact matching record and count remain available on Transactions
- **AND** native disclosure, Close, exit and relaunch preserve their specified behavior
- **AND** the SDK result contains no state-update runtime warning

#### Scenario: A comparison loses sidebar navigation

- **WHEN** a placement comparison removes native iPad sidebar navigation or loses destination state
- **THEN** that comparison is not integrated even if the runtime warning disappears

#### Scenario: Open and use the native iPad sidebar in both poses

- **WHEN** the accepted-account navigation regression finishes its existing root checks in portrait and in landscape on iPad
- **THEN** it opens the native sidebar with one ready ToggleSidebar activation if native vertical cell navigation is not already visible
- **AND** all five native navigation cells show their full destination labels in vertical order with the expected selection
- **AND** an original screenshot records the open sidebar in each pose
- **AND** one native Capital cell activation opens actual Capital content and selects Capital
- **AND** the original root, chrome and rotation assertions remain; phone navigation keeps its existing path
