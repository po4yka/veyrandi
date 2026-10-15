## Tests-first candidate

Production is unchanged. No compiler or native run has been performed by this worker.

NativeEntrySessionTests/failedDraftReadBlocksEveryNewEntryModeUntilSuccessfulRetry and failedDraftReadCannotBeClearedByRepeatingRecentIntoANewDraft. Existing defaults failure tests must remain green. Native automatic-route regression uses a namespace-restricted Root composition seam that fails reads while preserving real writes.

## Observed red (Root)

`draft-read-red.log`: terminal exit 1, four methods / one suite, 13 actual issues in 0.095 seconds. All three new-entry modes created/wrote drafts and cleared the failure; Repeat recent replaced draft/saved state and cleared the error. The included defaults failure method passed. Root ran the named focused filter through build-gate, jobs 4, with export-outcome-audit-stage/.build as its scratch path.

## Candidate implementation

Session draft-family readiness is independent of entry defaults and individual writes. New-entry session boundaries require a successful family read. Automatic/manual/recent routing checks the resulting unaccepted draft; chooser controls stay disabled while unread or failed. Successful retry enables creation; defaults failures still permit manual input. Prepared Discard is unchanged pending its separate native red. Worker ran no compiler or native test.

## Observed focused public green (Root)

`draft-read-green.log`: terminal exit 0, complete `NativeEntrySessionTests`, 23 methods / one suite in 0.039 seconds. Existing defaults-read/manual, unknown-outcome, confirmed-discard and replay regressions passed. Root used the machine build gate and its retained scratch cache. No installed native acceptance is claimed by this public result.

Root native SDK12 terminated0. Native12 draft-read method passed60.493s and preparedDiscard58.518s; batch65 due independentbefore-save backup pickerlookup failure, notwholepass. Actualdraftread decorator is DEBUG+validatedUUIDonly; callsrealread thenthrows, forwardswrites/removesunchanged. Relaunchwithoutflag recoversnormalconfiguredform. Root inspectedB3E72955: disabledautomatic/manual/recent, preservedaccepted12.50. Recoverywarning liesbelowcompactfold; prominence separatependingfix.
