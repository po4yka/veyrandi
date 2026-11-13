## ADDED Requirements

### Requirement: Bounded parallel Python source-check runner

The complete source-check Python runner SHALL execute every discovered test ID with at most the smaller of eight and the host CPU count concurrent worker processes. It SHALL reject zero discovered tests and continue to reject test failures, import errors, count mismatches and missing worker results. It SHALL retain parallel batching and SHALL NOT narrow test selection or change application behavior. This requirement replaces "Bounded nonempty Python source-check runner" of the `add-app-navigation-shell` change.

#### Scenario: High-core host

- **WHEN** the public runner starts on a host reporting more than eight CPUs
- **THEN** a bounded concurrency regression observes no more than eight simultaneous test workers
- **AND** all discovered test IDs still execute

#### Scenario: Low-core host

- **WHEN** the public runner starts on a host reporting two CPUs
- **THEN** a bounded concurrency regression observes no more than two simultaneous test workers

#### Scenario: Empty discovery

- **WHEN** the selected source-test directory discovers zero tests
- **THEN** the runner exits nonzero with an explicit diagnostic
- **AND** it does not report a successful complete Source check

### Requirement: Concurrent independent source checks

The local check command SHALL first check the pinned tool versions. It SHALL then start every independent source check at the same time and wait for all of them to finish. It SHALL keep the output of each check apart from the output of the other checks. When one or more checks fail, it SHALL print the name and the complete output of each failed check to standard error, exit nonzero, and not start the package tests. When all checks pass, it SHALL run the package tests and the coverage floor in the same order and with the same arguments as before. It SHALL run every source check that it ran before, and it SHALL NOT retry a failed check or report a pass for a check that stopped without an exit status.

#### Scenario: All source checks pass

- **WHEN** every source check exits zero
- **THEN** the package tests start only after the last source check has finished
- **AND** the package test, coverage export, and coverage floor commands are unchanged

#### Scenario: One source check fails

- **WHEN** one source check exits nonzero while other checks still run
- **THEN** the command waits for the other checks, prints the failed check's name and its complete standard output and standard error to standard error, and exits nonzero
- **AND** it does not start the package tests

#### Scenario: Several source checks fail

- **WHEN** two or more source checks exit nonzero
- **THEN** the command names each failed check with its own output, not mixed with the output of another check

#### Scenario: A tool version differs

- **WHEN** a pinned tool reports a different version
- **THEN** the command exits nonzero before it starts any source check

### Requirement: Source checks reuse unchanged artifact results

A source check MAY skip work only when its inputs are provably unchanged since a passing run. The icon validator SHALL skip only the pixel comparisons, and only when a stamp from a passing run matches a digest of the validator script and both icon manifests. It SHALL still read every icon file, check its pinned SHA-256, and decode its PNG structure. The artwork LFS check SHALL use Git's comparison of working files with the index instead of a full rehash, and it SHALL reject artwork entries that Git does not compare because they are marked assume-unchanged or skip-worktree. A reused result SHALL be reported as reused.

#### Scenario: Unchanged icon manifests

- **WHEN** the validator script and both icon manifests equal those of the last passing run
- **THEN** the icon validator skips the pixel comparisons, still checks every hash and PNG structure, and says that the pixels match the last pass

#### Scenario: A refreshed hash after a passing run

- **WHEN** a layer image changes and its manifest hash is updated after a passing run
- **THEN** the stamp does not match and the icon validator compares the pixels again and rejects the drift

#### Scenario: An edited artwork file

- **WHEN** the bytes of a hydrated artwork file differ from its staged LFS object
- **THEN** the artwork LFS check fails and names the file

#### Scenario: A hidden artwork entry

- **WHEN** an artwork entry is marked assume-unchanged or skip-worktree
- **THEN** the artwork LFS check fails and names the entry
