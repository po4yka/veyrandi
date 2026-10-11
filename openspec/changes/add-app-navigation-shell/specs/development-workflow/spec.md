# Development workflow delta

## MODIFIED Requirements

### Requirement: Shell strings use the package catalog
Text shown by `VeyrandiUI` SHALL resolve against the package resource bundle and a string catalog with English and Russian entries, not against the host app bundle.

#### Scenario: Russian locale
- **WHEN** the app shell renders with the Russian locale
- **THEN** its destination titles, toolbar labels, and messages use the Russian catalog entries

#### Scenario: English locale
- **WHEN** the app shell renders with the English locale
- **THEN** its destination titles, toolbar labels, and messages use the English catalog entries

## ADDED Requirements

### Requirement: Repository Xcode commands bound compiler workers
The repository build, analysis, test, snapshot recording, Release verification, and Swift LSP preparation commands SHALL pass exactly one `-jobs 4` argument pair to each `xcodebuild` invocation. They SHALL preserve their test selection, package resolution, signing, analysis, recording, and verification rules. The machine-wide build gate SHALL still own heavy command execution.

#### Scenario: Public Xcode entrypoint
- **WHEN** `tools/build.sh`, `tools/analyze.sh`, `tools/test-ios.sh`, `tools/record-snapshots.sh`, `tools/verify-release.sh`, or `tools/prepare-swift-lsp.sh` reaches its Xcode command
- **THEN** the command explicitly limits compiler workers to four
- **AND** a command-routing regression verifies the actual arguments without starting a compiler or Simulator
