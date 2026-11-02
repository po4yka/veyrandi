# Design

## Context

The public boundary is `NativeBackupTests.testHiddenRestoreMasksFinancialSourceAndDestinationNames` on the installed app. It creates and verifies a real synthetic encrypted backup before waiting for `native.data.restore.open`. Nearby callers perform bounded downward scrolling first. Source alone does not prove why the full gate failed.

## Goals / Non-Goals

**Goals:** Reach the actual native restore command and preserve complete privacy assertions with actual failure evidence.

**Non-Goals:** Production restore changes, fake file delivery, new skips, relaxed readiness assertions, larger deadlines, retries or real user data.

## Decisions

First capture the original command and full screen around the unchanged readiness wait. Run this original method separately from analysis geometry on the released dedicated Simulator. If the native screenshot and frame prove the command is offscreen, use the same bounded native navigation pattern as the other restore callers and verify the original method. If it is visible but disabled or the backup failed, report that evidence before changing scope.

The test and diagnostics run on the main actor with synthetic account data. No changes to the full-gate Simulator or source stores are required.

## Risks / Trade-offs

Diagnostic capture adds observation overhead. A green diagnostic run alone does not establish the full-gate cause. Preserve original and focused results separately.
