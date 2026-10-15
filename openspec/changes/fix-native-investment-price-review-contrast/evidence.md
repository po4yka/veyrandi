# Evidence

Main baseline: `57e902666d9f674df4a0b51b66d46bbad1e50dd1`. Required pending A5 quote-context source is captured read-only from `subscription-v2-native-commit`; `NativeInvestmentPriceReviewFacts.swift` is not yet present on this main baseline. This patch must follow that source, not replace it with an older owner implementation.

Actual expected visual red: batch6 `NativeInvestmentTests/testFailedQuoteCorrectionReopensOriginalAndProposedFactsInUnfinishedChanges` passed349.383s and kept `audit-quotes-books-title-subscriptions-6-attachments/08A067CA-3CB7-4B01-AD37-B3D44BEEE122.png` at timestamp1792021182.136. The functional pass does not prove contrast. Independently viewed the original1206×2622 PNG and sampled only the actual value/header glyph regions. Source image remains unchanged.

| Leaf | Original pixel region (left,top,right,bottom) | Dominant foreground/background RGB | Flat core pixels | Ratio |
| --- | --- | --- | --- | --- |
| Original header | 95,925,510,990 |133/133/139 on242/242/247 |3651 |3.2871497452 |
| Original20 |945,1070,1115,1125 |138/138/142 on255/255/255 |1404 |3.4388767892 |
| Original EUR |1008,1220,1115,1280 |138/138/142 on255/255/255 |953 |3.4388767892 |
| Original date |690,1375,1115,1435 |138/138/142 on255/255/255 |3066 |3.4388767892 |
| Original source |815,1530,1115,1590 |138/138/142 on255/255/255 |2281 |3.4388767892 |
| Original selection |600,1685,1115,1745 |138/138/142 on255/255/255 |3809 |3.4388767892 |
| Proposed header |95,1870,520,1935 |133/133/139 on242/242/247 |3948 |3.2871497452 |
| Proposed25 |945,2030,1115,2090 |138/138/142 on255/255/255 |1387 |3.4388767892 |
| Proposed EUR |1008,2185,1115,2245 |138/138/142 on255/255/255 |953 |3.4388767892 |
| Proposed date |690,2340,1115,2400 |138/138/142 on255/255/255 |3066 |3.4388767892 |
| Proposed source |810,2495,1115,2555 |138/138/142 on255/255/255 |2281 |3.4388767892 |

The proposed selection is below this actual frame and was not sampled. The component's shared selection foreground is changed and the native regression will measure both Original and Proposed selections once fully visible. No pixel proof for that absent leaf is inferred.

Strict OpenSpec validation passed before behavior and after the final source: `./tools/openspec.sh validate fix-native-investment-price-review-contrast --strict --no-interactive`. Strict SwiftLint and swift-format passed on the three owned Swift files.

The new native helper uses main's existing `NativeExactValuePixels` exact glyph crop/contrast algorithm with the unchanged4.5 floor. It requires actual light canvas and complete viewport bounds, measures the two exact headers plus ten identified quote leaves, and extracts the expected date only from the previously captured original row label's explicit English semantic prefix. It does not infer current time or reconstruct financial review. Every A5 original/proposed date/source/selection/cash/holding/relaunch assertion remains intact, including Root's corrected frame-directed reach and the separate Detail contrast call. The private save helper becomes throwing and all three existing callers gain `try`; the retained method becomes throwing and requests/restores light appearance. Direct normal correction invokes the check before reviewed25 Save; retained real-failure/relaunch invokes it before confirming the original queue item.

No compiler, Simulator or new automated visual test was run by this worker. Root owns SDK and native direct/retained execution. Task4 remains open; normal light contrast green, other sizes/languages and hidden appearance are not claimed.

Root SDK compile0. Native direct `audit-direct-export-9` terminated0 and passed400.064s; retained original `audit-quote-contrast-budget-8` price method passed430.611s (batch itself failed unrelated checks). Both paths measure2headers and10exact original/proposed fields at4.5 floor before save. Root inspected directDA556/D95B and retained890/B4A captures: full20/25/date/currency/manualorigin/selection, clearconfirmation. Observed originalamount21:1 and proposedheader18.8194:1. No other appearances/fullgate claimed.
