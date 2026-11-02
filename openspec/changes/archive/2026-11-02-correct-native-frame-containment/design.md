## Context

Closed phone2 outcome `.local-output/phone-chrome-empty-search-current/outcome.json`, SHA256 ade0476f7890942c38bff6634f7bf4dae15024e2f6bc917a4b5b00ecc10bdd6a, records EN both-pose PASS331.920s and Russian largest FAIL127.757s. SDK warnings and emitter events are empty; final source/products/config/signatures and owned cleanup passed. This is not a successful Russian journey.

The original empty-result PNG AEE6A59A-EF7E-4DFD-A1C9-313BFC4DF417 and AX DEE98C6B-F3F0-41F5-9FC3-CE00967619D0 prove the after-Close assertion passed. The subsequent header PNG361D4996-851D-4E91-B55D-791F8A7A4B41 and AX2E7686ED-BFCE-43F3-A04B-7A03364B456F show the complete header at(16,323,370,90.66666666666669), against viewport(0,323.00000000000006,402,467.99999999999994). Drag trace B448A58F materializes it;9A1A5296 retains the same geometry after the eighth movement. The viewport's minimum is the next representable CGFloat after323. The parent inspected both originals.

## Decisions

First extract the current strict predicate, with fail-closed finite, positive-size frame validation, into ShellFrameContainment under Tests/VeyrandiShellTests. Package discovery includes it automatically; project.yml explicitly includes the same source in VeyrandiUITests. No application module API or OCR policy is added.

The public pure boundary is contains(frame,in:viewport), backed by one comparisonFrame function that also supplies the fixture's horizontal, height and direction decisions. The RED stage keeps comparisonFrame strict: no neighboring coordinate is normalized yet. Tests specify the approved final behavior and must fail before the repair is implemented.

After observed RED, normalize an outward minimum only when it equals the viewport minimum's nextDown, and an outward maximum only when it equals the viewport maximum's nextUp. Never chain normalization or round to pixels. Validate both original inputs before comparison. Use the resulting edges consistently in every fit/direction decision, while native drags and retained observations continue to use original coordinates.

### Scenario: Exact or immediately adjacent shared edge

WHEN valid nonempty frames fit at all edges except an immediately adjacent representable coordinate at a shared boundary, THEN treat the shared boundary as equal. The actual323/323.nextUp observation and all four edge directions must pass after the repair.

### Scenario: Real clipping

WHEN any edge exceeds the viewport by two representable neighbors, a substantive subpixel distance or one physical pixel at scale3, THEN reject complete containment. Other edges cannot compensate for the violation.

### Scenario: Invalid frame

WHEN either rectangle is null, infinite, nonfinite, zero-sized or negatively sized, THEN reject it before comparison. No invalid geometry can authorize a gesture or a successful journey.

## Risks and limits

Pixel-grid rounding would also erase genuine subpixel clipping and is rejected. A fixed epsilon or padded viewport is not authorized. Native CGRect values are measured point coordinates; one representable neighbor addresses only their shared-edge representation. Pure tests alone prove this policy, not a native journey. The complete original Russian method and EN companion subsequently passed after normal signed build, within600seconds each and1200seconds for the command, with exact2 strict passes, SDK[], emitter0/events0 and all source/product/config/signature/owned-cleanup guards. Receipt304cbd3c is recorded in evidence.md. Active empty Search readability with a keyboard, spoken VoiceOver and broader composition remain unverified.
