# J-079 — Control financial fact privacy and delivery

Status: Planned.

## Goal and linked features

Configure discovery and optional sharing without exposing financial details by default. Features: F-066, F-069–F-077, F-089, F-140, F-148, F-149.

## Preconditions

A local private profile exists. Rankings, optional location, notification delivery, and remote AI have independent controls.

## Main path

1. Select region manually and choose fact topics. Review any optional household or cohort fields before providing them.
2. View a fact while amount hiding is enabled. Explain that a rank can reveal financial information even without an exact amount.
3. Choose an optional reminder frequency and preview locked-notification text. Keep sensitive comparisons inside the authenticated app.
4. If sharing is requested, preview included amounts, rank, population, source date, and qualification. Confirm the specific output and destination.

## Result

Only authorized facts appear on selected surfaces. Fetching public data never requires sending the private profile, and notification refusal leaves in-app use available.

## Recovery and alternatives

Cancel a share with no output sent. Denied location access preserves manual region choice. Turning a topic off removes its future prompts; deleting source records invalidates dependent facts. Revoked shared-book access blocks its derived results. Explain that already exported copies cannot be recalled automatically.

## Selected defaults and activation gates

Profiles, cached facts and saved snapshots are protected local data. Notifications are generic by default, and sharing previews exact contents/destination. Exported copies cannot be recalled by local deletion. Remote explanation requires separate minimized consent; percentile values remain sensitive.

Follow [F-149](../../features/insights/f-149-fact-privacy-controls.md) and the
[product baseline](../../product-decisions.md). Synthetic values do not establish
real population coverage or production provider approval.
