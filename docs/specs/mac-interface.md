---
paths:
  - Mac
  - Sources/VeyrandiPresentation
  - tools/swift_rules.py
  - config/module-imports.json
  - project.yml
---
# mac-interface Specification

## Purpose
The native Mac interface defines the structure, commands, shared elements, and module boundary of the Mac app so that it follows the conventions of macOS and shares one look and feel with the iPhone and iPad app.

## Requirements

### Requirement: Mac views belong to the Mac target

The Mac app SHALL build its windows, navigation, forms, and menus from views of the Mac target. No file of the Mac target SHALL import the module that holds the iPhone and iPad screens.

#### Scenario: Source check

- **WHEN** the source rules run on the Mac target
- **THEN** a file that imports the iPhone and iPad interface module fails the check
