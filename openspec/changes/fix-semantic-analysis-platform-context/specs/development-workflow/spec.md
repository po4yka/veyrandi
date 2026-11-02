## ADDED Requirements

### Requirement: Semantic analysis uses the active platform context

The semantic analysis gate SHALL use fresh host compiler evidence for source
files with explicit macOS conditional declarations and fresh iOS Simulator
evidence for other selected files. It MUST verify the target and source
membership of each selected context.

#### Scenario: macOS test declarations use their real host context

- **WHEN** a selected test source contains an explicit macOS conditional declaration
- **THEN** the analyzer uses a fresh macOS compiler invocation that includes that source and its module sources
- **AND** every other selected source remains covered

#### Scenario: Swift driver forwards linker operands

- **WHEN** an actual compiler log forwards an operand through `-Xlinker`, including `@loader_path` or a linker file list
- **THEN** compiler evidence preserves that opaque linker operand without opening it as a Swift response file or counting it as a Swift source
- **AND** actual Swift response files are still expanded and a missing response file fails the gate

#### Scenario: current host target spelling is verified

- **WHEN** a host compiler invocation uses the `apple-macos` or `apple-macosx` target spelling and an actual MacOSX SDK
- **THEN** the platform plan accepts its actual source inputs as host evidence
- **AND** a different platform or SDK cannot replace the required host context

### Requirement: Semantic analysis keeps full coverage and fails closed

It MUST retain full first-party compiler coverage, selected-file analyzer
counts, warnings-as-errors, strict diagnostics, locked packages and isolated
build output. It SHALL fail instead of using a different platform when required
evidence is missing.

#### Scenario: required host invocation is missing or wrong

- **WHEN** required host compiler evidence omits the source or uses an iOS target
- **THEN** planning fails and names the missing or invalid platform context

#### Scenario: platform routing does not hide a real finding

- **WHEN** the selected analyzer reports an unused import or compiler diagnostic
- **THEN** the gate fails without suppressing, filtering or skipping the diagnostic
