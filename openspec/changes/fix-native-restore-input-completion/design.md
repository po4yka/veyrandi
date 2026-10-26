# Design

## Context

Restore is a native pushed List with fileImporter and an existing Bool FocusState bound only to the recovery-code SecureField. Its unconditional keyboard toolbar persists outside code input. The original own-AUT event occurred before file-choice interaction; this corrects delayed SDK-warning context attribution but does not establish an exact app source frame or SDK defect. DESIGN.md privacy and existing Restore selection/recovery contracts remain authoritative.

## Goals / Non-Goals

Goals: one native Done while recovery code is focused, disappearance and keyboard dismissal after one activation, retained original input/review authority, empty original SDK warnings and preserved disclosure/wiping behavior.

Non-goals: new focus ownership for the name field, code decoding, file-provider behavior, altered restore operations, callbacks, permission prompts or error handling.

## Decisions

Remove the keyboard ToolbarItemGroup and Spacer. Under the existing editingCode Bool, expose one confirmationAction ToolbarItem. Its unchanged action sets only editingCode to false. Keep the complete Done label and ID; only a min44 frame and content shape belong to the whole native Button. Keep the default native toolbar style and font, with no fixedSize or plain/custom style. No new state, task or abstraction is needed. The existing native navigation back action remains unchanged.

Do not alter importing, file, name, code, pendingID or session. Keep the SecureField and its keyboard type/binding in place. Preserve the Review action's original code/file/name eligibility, resume-versus-prepare dispatch, busy/disclosure guards, original preparation discard rules and accepted/review/history branches. Keep code wiping on loss of disclosure, disappearance, discard and prepared review exactly as before. When editingCode is false, including file import, this view contributes no Done keyboard host. Do not infer that this changes the system provider's own UI.

The original testBeforeSaveRestorePreparationCanDiscardItsOriginal is the public boundary. Its existing Done predicate requires keyboard and Done disappearance before Review; all original failed-save/discard/relaunch facts remain. Retain strict result, SDK array and own-AUT events. Current Investment4 does not exercise Restore. No new mirror test is needed. The separate system destination precondition below does not change application-action waits.

The later original phone method passes, including its existing single Done and disappearance predicate. Add post-hoc focused geometry and retention coverage at that same activation. Bind one actual Done in its native navigation bar, require the complete Done label and an enabled clear44-point target, and retain only that bar's crop. Do not attach a full window, full AX or recovery-code text. Compare the secure field's before/after value with a Boolean assertion that cannot print either value. The original successful Review path remains the proof that the actual code was retained. Keep the selected source, destination, absent preparation/saved state, original keyboard/Done disappearance predicate, verified delivery, failed retention, discard and financial relaunch body. Do not add another tap, route, focus assignment or timeout. The earlier complete journey pass is not evidence for these added checks.

## Risks / Trade-offs

Native navigation must keep its back action and complete Done usable at supported text sizes. The original warning has a verified framework path but no exact source dimension. The unchanged name field has separate native input behavior; this candidate does not broaden the recovery-code focus contract. No data migration or compatibility path applies.


## Cold system file destination readiness

The current phone method fails before Restore: the system exporter is a blank remote sheet and its Save action is absent during the shared ten-second wait. Archived logs bind the request to AUT98162 and show that DocumentManagerUICore.Service starts33.5seconds after the request. No service readiness or delivery was established before the test ended.

Use one named60-second wait only for the first native system Save destination after the unchanged export action. Keep the same existence predicate and fail when it expires. Do not retry, tap again, warm a different application or infer readiness from a process. The application-action and code Done waits remain ten seconds, and the complete method remains within its existing600-second bound. A real Save action, observed On My iPhone destination and verified file delivery must still precede Restore. No production provider behavior changes. The complete original method must pass before qualification.
