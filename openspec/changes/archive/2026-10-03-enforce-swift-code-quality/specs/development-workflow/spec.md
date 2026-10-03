# Spec Delta

## ADDED Requirements

### Requirement: Explicit Swift quality budgets

The repository MUST lint application, shared modules, all test layers, and the
package manifest. Production budgets SHALL be file length 400/600, type body
200/300, function body 50/80, closure body 40/60, parameter count 5/8, cyclomatic
complexity 10/15, nested types 1/2, nested functions 2/3, and tuple size 3/4.
Pairs mean warning/error thresholds; strict checks SHALL fail on either severity.
Type budgets MUST include extensions and protocols. Default parameters and
switch cases MUST count. Function/type lengths use the linter's code-line count.
Test-only overrides SHALL be file 800/1000, type 400/600, function 100/150, and
parameter count 8/10. Other budgets and safety rules SHALL remain active in tests.

#### Scenario: Type exceeds the production budget

- **WHEN** a production type has 210 code lines in a file below 400 lines
- **THEN** the strict lint command fails with a type body length violation

#### Scenario: Tests use a larger fixture budget

- **WHEN** a test type has 210 code lines and meets the other rules
- **THEN** it passes the test-specific type budget
- **AND** a production type of the same size still fails

### Requirement: Semantic analysis must have current compiler coverage

The analysis command MUST use a fresh isolated build directory and raw compiler
invocations for the app, shared modules, and all test layers. It SHALL run enabled
SwiftLint analyzer rules with strict severity, reject missing source coverage,
and retain logs. The build MUST use locked packages, strict Swift concurrency,
and warnings as errors. Analysis SHALL not install or boot a Simulator or change
source files. An unsupported command argument MUST fail before build actions.

#### Scenario: A file is absent from compiler evidence

- **WHEN** analysis evidence has no compiler invocation for a current Swift source file
- **THEN** the analysis gate fails and names the missing file

#### Scenario: An import is not required

- **WHEN** a compiled source imports an unused module
- **THEN** semantic analysis fails with an unused import finding

#### Scenario: Unknown analysis argument

- **WHEN** the analysis command receives an unsupported argument
- **THEN** it fails with usage information before invoking build tools
