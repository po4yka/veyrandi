# Evidence

Revision: `main` at `250e96442`. The change has no code, so no build and no test ran.

Source read:

- `Sources/VeyrandiUI/Analytics/NativeAnalyticsLead.swift`, `NativeAnalyticsSpectrum.open`: the key `category` opens the records of the category, `uncategorized` opens the records with no category, and `other` opens `.analytics(.categories)`.
- `Sources/VeyrandiUI/DesignSystem/LumenSpectrum.swift`, `counts`: the hidden state gives no thread counts at an accessibility text size and the equal groups at each other size. `ranked`: the incomplete and negative states, and the shares state at an accessibility text size or with `layout.steepest >= 1`.
- `Sources/VeyrandiUI/DesignSystem/LumenSpectrumPaint.swift`, `drawThreads`: with no thread counts the paint draws the neutral threads into the prism and no group.

Checks:

- `./tools/openspec.sh validate correct-analytics-spectrum-requirements --strict --no-interactive`: valid.

Gap: no image and no test shows hidden amounts at an accessibility text size. The statement comes from the source read.
