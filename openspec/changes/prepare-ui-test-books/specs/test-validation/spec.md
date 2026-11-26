## ADDED Requirements

### Requirement: Prepared UI test books

In DEBUG builds only, a UI test SHALL start in an accepted book that the app writes from `-native-test-book` into the empty isolated store of `-native-test-store`, through the application commands that the screens use. A relaunch with the same store SHALL write nothing. A test that checks a setup flow itself SHALL keep that flow in the interface.

#### Scenario: First open of a prepared book

- **WHEN** a UI test launches a fresh isolated store with a prepared book of two EUR accounts, a category, and one expense
- **THEN** Overview shows exactly the two accounts with their opening balances less the expense
- **AND** Transactions shows the one expense with its category

#### Scenario: Relaunch of a prepared book

- **WHEN** the same test relaunches the same store with the same prepared book
- **THEN** the accounts, balances, and the one expense are unchanged and nothing is written twice

#### Scenario: Release build

- **WHEN** the Release app is built
- **THEN** it contains no prepared-book type and does not read the launch argument

### Requirement: Complete local UI lane on Simulator clones

The complete local `ui` lane SHALL run as one command with one build on eight clones of the dedicated Simulator unless `VEYRANDI_TEST_WORKERS` sets another count from 1 to 8. A filtered run and every other lane SHALL use one device unless that variable sets the count for the `ui` lane. CI SHALL keep one worker.

#### Scenario: Complete and filtered runs

- **WHEN** `tools/test-ios.sh ui` runs with no filter and no worker count
- **THEN** xcodebuild receives parallel testing with eight workers
- **AND** a filtered `ui` run without a worker count receives parallel testing disabled

## MODIFIED Requirements

### Requirement: Accepted-root semantic audits

The two every-root semantic accessibility fixtures SHALL reach the actual accepted application through the prepared accepted book and inspect current native content before auditing each of five roots. They SHALL preserve all original enforced semantic audit types.

#### Scenario: Normal and largest accepted roots

- **WHEN** either every-root method runs in normal or largest English text
- **THEN** it opens the synthetic first account from a prepared book in a fresh store and selects all five roots
- **AND** each actual accepted content identity must exist before elementDetection, hitRegion, sufficientElementDescription and trait audit

#### Scenario: Menu boundary remains separate

- **WHEN** this two-method correction is integrated
- **THEN** the original five-method inventory remains present and the three Menu methods and helper remain unchanged
- **AND** Menu geometry, appearance, contrast and complete native acceptance remain uncredited

### Requirement: Accepted toolbar and native Search fixtures

Toolbar and Search fixtures SHALL establish the accepted application through the prepared accepted book in a fresh per-case store. They SHALL inspect actual native destination facts and preserve existing chrome, localized labels and control reachability checks.

#### Scenario: Accepted roots in both languages

- **WHEN** the five toolbar cases inspect accepted content and normal or largest-text controls
- **THEN** all five destinations retain their actual native identity and navigation title
- **AND** Capital contains exactly one known synthetic EUR account with the full exact localized zero amount, while Transactions contains zero actual transaction rows
- **AND** the current Overview dashboard exposes its period and the previous/next-period controls instead of requiring Capital account rows
- **AND** toolbar labels and controls remain present and reachable without an obsolete empty-root substitute

#### Scenario: Explicit native Search lifecycle

- **WHEN** the three Search cases enter Transactions and activate Search
- **THEN** the native field and keyboard appear only after its command
- **AND** localized Close returns to the same root and a subsequent Search starts empty
- **AND** Search submission preserves the exact query with the keyboard dismissed, while explicit Clear removes that query
- **AND** no actual transaction result row is invented

#### Scenario: Separate unresolved boundaries

- **WHEN** another method fails Menu interaction or requested System appearance
- **THEN** the failed method remains unaccepted and does not become part of this eight-method fixture closure
- **AND** no audit filter, image baseline update, palette or production UI change is used to accept these fixtures
