## Source and review boundary

DESIGN.md requires the canonical secondary caption color, primary meaning-changing Estimate and Incomplete words, and the selected Slate shell tint. Commit `46f612ad` changed the card caption role; `897b40ef` and `bb511fd0` changed ShellTint. The actual comparison reaches the original baseline paths and records all 34 results, so missing files or selector omissions are not the cause.

Review every generated image at its native dimensions. Compare original and actual image bounds, alpha, exact text, wrapping, spacing and changed pixel regions. A parent caption foreground must not replace the primary status-word role. Any unexplained difference remains failed and is investigated before reference acceptance.

Each runtime profile is generated on its exact dedicated device and runtime. Never copy one profile to another, record during normal CI, or change comparison precision. Explicit recording produces candidates only; reviewed normal comparison is the green boundary. Preserve original red result bundles and source images.

TDD applies at the existing native image-comparison boundary: retained actual comparison red, source correction and reviewed candidates, then all normal comparisons green. This adds no production behavior or new test dependency. Complete application UI, iPad interaction, voice, provider and cloud acceptance remain separate.
