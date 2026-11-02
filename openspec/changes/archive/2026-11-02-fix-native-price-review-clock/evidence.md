# Price review submission clock fix

Ownership: new typed UI NativeInvestmentPriceSubmission, one narrow price form Save call, and3 Integration test files. Source baseline is the actual composite-current A5/4 direct/retained price overlay; baseline Form included. Dependencies are hash-listed in owned-paths.json and not overwritten. No general Session API, Core, persistence format, App/catalog/graph/Git/device change.

## Actual defect and native red
The original native failed retained correction ran168.013s in `subscription-v2-native-commit/.local-output/audit-corrected-positive-1.log`: genuine20 saved,25 prepared, actual failedSave and restart reached original retained row. Missing original.amount is a content fallback, not virtualization: read-only164s frame extraction from its actual52A9FBD4…mp4 (`b/retained-quote-failure-last.png`) displays generic Selected unit price25/EUR/date and enabled Save reviewed changes. This confirms current basis and nil price reconstruction. The helper requires quote.observedAt==retained.preparedAt, while native prepare and save previously used distinct Date() calls.

## Public TDD
All test commands used `build-gate -- mise exec -- swift test --jobs 4 -Xswiftc -warnings-as-errors --filter NativeInvestmentPriceSubmissionTests` in existing durable-delivery-check.
- `price-review-clock-red-3.log`: build3.22s;2 methods/1suite failed with2 actual issues (.083s): exact retained review absent; readonly-retention path never reached.
- `price-review-clock-green-2.log`: build12.39s;2 methods/1suite passed .119s.
- `price-review-clock-regression-green.log`: build5.02s;8 methods/1suite passed .342s. Cases use preparation T+3, dispatch T+8 or later, real SwiftData ledger/review stores, actual Session/executor and restart. No sleeps or matching-time reconstruction substitute for the production boundary.

Mandatory coverage: delayed actual before-save ledger failure retains exact command/digest/observation time, original20/proposed25 reconstruction and same-command restart/acceptance once; readonly review save prevents financial dispatch; actual review persistence with controlled failed ACK/read proves exact original reconciliation/restart (controlled failure only, not success); actual ledger after-save lostACK and saved retry reconciles original receipt; wrong pending units/clock/payload remain untouched; wrong receipt with same operation does not confirm original; real unrelated generation change and controlled access/store/principal read changes block before retention. Financial/events/holdings remain unchanged apart from the accepted quote. No provider/live proof.

The first command ran after a test-file write failed and contained0tests, so no behavior credit. Compiler-only missing Synchronization/Core import attempts also earned no credit. Exact source/test scoped SwiftLint strict and swift-format exit0 after formatting (`price-review-clock-lint-2.log`, `price-review-clock-format-2.log`). Strict OpenSpec validated before behavior.

## Remaining native check
Root must compile new UI source and run unchanged `NativeInvestmentTests/testFailedQuoteCorrectionReopensOriginalAndProposedFactsInUnfinishedChanges`, inspect exact original20/proposed25 date/currency/origin/selection and saved125 state/relaunch. Existing native route red is retained; no new native/visual green claimed. The new form call is inside the iOS branch and needs Root SDK capture. Other quote review/contrast overlays remain unchanged; common pending detail's observed large navigation-title clipping is a separate Root finding.

## Observed native integration
Root built the retained composite with `build-gate -- xcodebuild build-for-testing -jobs 4` for dedicated iPhone17 iOS26.5 DCE0DDC9-26FC-4A54-99E2-897D9C59E63D, ad-hoc Simulator signing. `audit-quote-contrast-budget-8` ran `NativeInvestmentTests/testFailedQuoteCorrectionReopensOriginalAndProposedFactsInUnfinishedChanges` and passed in430.611s. The enclosing3-method batch failed in the independent direct-caption geometry and full Budget accessibility audit; it is not a full pass. Root inspected retained original20 and proposed25 captures8903287D/B4A074FB, with full date/currency/manual origin/selection. Confirmed125, unchanged cash500/quantity10/cost100 and restart. Exact original amount contrast21:1, proposed header18.8194:1. No provider/cloud/device acceptance.

Fresh reconstructed `retained-clock-public.log` terminated0: PriceSubmission8 methods and retainedPrice3 in2suites; existing retained metadata/preparation5 in2suites. Direct native400.064s and original failed-save/relaunch430.611s passed; scoped source lint/format and SDK build0.
