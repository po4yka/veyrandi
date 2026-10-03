# J-071 — View an income position

Status: Planned.

## Goal and linked features

Read a supported income band and understand why a second comparison may be unavailable. Uses F-140, F-141, and F-150–F-153.

## Preconditions

A complete synthetic profile has compatible annual income of 45,000. A synthetic historical country distribution has a threshold of 40,000 at percentile 60 and 50,000 at percentile 70. Units and price basis match. Its publication date differs from its observation year.

## Main path

1. Open Income comparison and inspect the reviewed profile value and definition.
2. Select the compatible country distribution. Inspect its observation year, publication date, population unit, and coverage.
3. Request the comparison. Open the result explanation and inspect the two bounding thresholds.
4. Read the supported percentile 60–70 band and corresponding top 30–40% band under the stated boundary convention.
5. Request a global comparison. If only national or consumption-only data is available, inspect the unavailable state and return to the valid country result.

## Result

The value is placed within the documented country band. The app does not invent percentile 65, call consumption income, or describe historical estimates as a live ranking.

## Recovery and alternatives

A missing threshold, incompatible price year, or unsupported tail prevents a rank. The user can select another compatible period or correct the profile. A failed refresh keeps a labelled prior result only under the accepted freshness policy.

## Decisions

Choose admissible distribution methods, ties, and rounding. A global result requires its own compatible distribution.
