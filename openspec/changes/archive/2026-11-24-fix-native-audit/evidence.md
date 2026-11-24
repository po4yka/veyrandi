# Evidence

The change had 21 checked tasks and no evidence file. On 2026-11-24 the owner asked for each stated check to run
again and for the real results to be recorded here. Each command below ran on 2026-11-24.

## Commands

| Id | Command | Revision | Result |
| --- | --- | --- | --- |
| H | `swift test` (host) | `4cdfc9e0` (`main`), detached work tree | exit 0; 1424 tests in 245 suites passed |
| U1 | `./tools/test-ios.sh unit VeyrandiShellTests/NativePlannedTextTests VeyrandiShellTests/NativeLocationAccessMappingTests VeyrandiShellTests/SystemSurfaceLinkRoutingTests VeyrandiIntegrationsTests/OnDeviceCaptureExtractorBoundaryTests` | `4cdfc9e0` with the `show-amounts-in-widgets` edits | exit 0; 28 of 28 tests passed |
| U2 | `./tools/test-ios.sh unit VeyrandiIntegrationsTests/CaptureDocumentBoundaryTests` | `ba814e10` | exit 0; 2 of 2 tests passed |
| UI | `./tools/test-ios.sh ui` with the ten selectors of the table below | `4cdfc9e0` with the `show-amounts-in-widgets` edits | exit 0; 10 of 10 tests passed |
| S | Read `NSCameraUsageDescription` in `App/InfoPlist.xcstrings` and the capture line in `Sources/VeyrandiUI/Resources/Localizable.xcstrings` | `4cdfc9e0` | English and Russian values present, state `translated` |
| V | `./tools/openspec.sh validate fix-native-audit --strict --no-interactive` | `4cdfc9e0` | exit 0, valid |

U1, U2, and UI ran on a dedicated iPhone 17 Simulator with iOS 27.0. The `show-amounts-in-widgets` edits change
only the widget disclosure rule, the widget views, and their tests; they change no input of a test in U1, U2, or UI
other than the Trip Live Activity scenario, which passed with them.

## Tasks

| Task | Check | Run | Result |
| --- | --- | --- | --- |
| 1.1 | `everyWidgetAudienceUsesGenericOutput`, `activityKitReceivesOnlyDayCountAndPresentation`; `NativeTripLiveActivityTests/testTripActivityKeepsPrivacyAndOpensItsTripFromEachSurface` | H, UI | passed |
| 1.2 | `revocationKeepsGenericAndUnrelatedRequests` | H | passed |
| 1.3 | `aMissingAccountDoesNotSubstituteAnotherAccount`, `selectedSpaceReadsOnlyItsOwnContent` | H | passed |
| 1.4 | `NativeEntryTests/testVoiceTranscriptGoesToReviewAndSaves`, `testVoiceWithTheMicrophoneOffShowsTheCauseAndOtherWays`, `testAnInterruptedRecordingKeepsItsTextAndRecordsAgain`, `testAMissingSpeechModelDownloadsBeforeRecording` | UI | passed |
| 1.5 | `aShareBoundaryNeverCreatesASmallerAmount(_:)`, 3 cases | H | passed |
| 1.6 | `anUnscopedShareStaysWithItsFirstBook`, `messageReplayKeepsEditedDraftsAndNeverReopensARemovedDraft` | H | passed |
| 1.7 | `aRejectedFolderKeepsTheAcceptedBookmarkAndUpload` | H | passed |
| 1.8 | `reportsUseGregorianMonthsWithAnAlternateDisplayCalendar` | U1 | passed |
| 2.1 | `anAddFailureRestoresTheSingleDisplacedReminder` | H | passed |
| 2.2 | `aKnownLinkWaitsForTheRegistryAndAnIdleShell`; `NativeSurfaceLinkTests/testUpcomingLinkOpensThePlanningAgenda` | H, U1, UI | passed |
| 2.3 | Camera consent text in English and Russian | S | present in both languages |
| 2.4 | `aPDFBeyondThePageLimitIsRejectedBeforeRecognition`, `anOverlongTextFileDoesNotReturnAPartialAmount`; `NativeEntryTests/testAPhotoWithoutTextSaysSoAndAnotherPhotoCanBeChosen` | U2, UI | passed |
| 2.5 | `cancelledLocationDoesNotStartTheService` | U1 | passed |
| 2.6 | `aBackgroundlessAccentedWidgetRemainsOnHomeAndCarPlayIsGeneric` | H | passed |
| 2.7 | `aFailedRunReportsNewDataOnlyIfABookChanged` | H | passed |
| 2.8 | `analyticsUsesTheSameWeekStartAsTheCalendar` | U1 | passed |
| 2.9 | `NativeEntryTests/testAReceiptPhotoIsReadOnThisIPhoneAndItsImageIsKeptWhenAsked`, which operates the crop controls | UI | passed |
| 2.10 | `aCancelledSearchDoesNotReturnAnOlderMatch` | H | passed |
| 2.11 | `NativePlacesTests/testMapAndListPassTheAudit` | UI | passed |
| 2.12 | `aDenseSpokeRingUsesTheList` | U1 | passed |
| 3.1 | Voice interruption, receipt photo, `NativeLockTests/testBackgroundUnlockRestoresTheIntendedAnalyticsRoute`, Trip Live Activity | UI | passed |

## Not run

These behaviors need a physical device. No Simulator check exists for them.

- Task 2.4: a failure of a real camera. The Simulator has no camera. The limits of a PDF and of a text file, and
  the photo without text, passed.
- Task 2.3: the system camera prompt on a device. Only the catalog text is checked.
- Task 1.4: an interruption of a real microphone. The UI tests use the test voice source.

## Later change

`show-amounts-in-widgets` replaces the generic widget content of tasks 1.1 and 2.6 (owner decision 2026-11-22).
Their tests `everyWidgetAudienceUsesGenericOutput` and `aBackgroundlessAccentedWidgetRemainsOnHomeAndCarPlayIsGeneric`
passed on `4cdfc9e0` and are replaced in that change. The test `retainedActivityPayloadRequiresTheMatchingCurrentSnapshot`
of the first fix of task 1.1 was removed in `eab43174`, because the Live Activity content became generic.

## Unrun lanes

The full `./tools/check.sh` gate, the complete `ui`, `ipad`, `e2e`, and `snapshot` lanes, and the analysis lane did
not run for this record. The checks above are the stated checks of the tasks.
