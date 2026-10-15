## Context

Root's batch6 retained quote method passed and kept `08A067CA-3CB7-4B01-AD37-B3D44BEEE122.png` under `audit-quotes-books-title-subscriptions-6-attachments`. The actual image shows exact original EUR20 and proposed EUR25. Independent flat-glyph samples have contrast3.4388767892 for value/context leaves and3.2871497452 for Original/Proposed headers. Proposed selection is below this frame; no pixel evidence is claimed for it from that frame.

Read DESIGN.md's4.5:1 regular text requirement and the root-screens native handoff at this snapshot's baseline. The actual native image establishes the expected visual failure; mockup geometry does not prove acceptance.

## Decisions

Set `Color.primary` at the read-only quote Text leaves and section headers. Keep action colors independent. Preserve all formatters, original/proposed/previous-selection objects, identifiers, hidden projection, captured source and financial intent.

Reuse main's existing `NativeExactValuePixels`. Recognize only exact value glyphs within their identified rows, verify actual light canvas and full row bounds, and measure against the unchanged4.5 floor. Extract the date value only from the previously captured exact original date label's explicit English `Price date, ` prefix; never infer it from the current clock. Existing equality assertions still bind original and proposed dates.

Native tests retain every A5 financial and review assertion. Add the same check before the direct reviewed25 Save and before the retained25 confirmation after real failure/relaunch. Stage this narrow style patch after A5, without copying older App, Core or full test files. Root owns native execution and graph registration.

## Non-goals

No quote reconstruction, source clock change, Session mutation, full investment appearance acceptance or new pixel algorithm. Other languages/sizes and hidden contrast remain unverified until their native checks run.
