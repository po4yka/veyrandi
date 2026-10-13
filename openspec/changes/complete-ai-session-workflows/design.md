# Context
Owners: F-160–F-167, F-180–F-188, F-190–F-195, AI architecture/provider plan, service-models, DESIGN.md and the existing AIR/AIE evidence calculator.

# Decisions
A per-book session store retains attempt metadata and immutable validated result snapshots. Completed results enter history; source edits make them stale, access loss blocks disclosure, and deleting local history does not claim remote deletion. Partial output stays transient. A follow-up retains a conversation identity only when scope, route, profile/model, language and source snapshot still match; changes start a separately reviewed thread. One response per thread. Save/dismiss/export/delete use explicit controls and retention metadata.

Profiles keep payer, account/workspace, recipient, model and capability evidence separate from credentials. The mockup stores synthetic opaque handles only. Bounded catalog review distinguishes permission from catalog presence and stale, retired, alias-changed and unknown capabilities. Local/PCC/ChatGPT/app-funded eligibility is explicit and never falls back automatically. Usage separates estimates, reported counts, calculated cost, reported charges and unknown settlement; retry is a visible new attempt and cannot erase uncertainty.

Periodic policies retain selected scope/route/recipients, consent expiry, cadence, cost allowance and private notification preference. Manual and simulated due generation share authorization guards and stable policy/period identity. Missed periods coalesce, repeated delivery does not duplicate, pause/revoke stop work, and denied notifications leave reviews in history.

# Validation
TDD at actual HTML controls and retained session effects. Existing deterministic AIE totals/evidence stay unchanged. Focused regressions, integration tests, strict OpenSpec, repository check and normal EN/larger RU/hidden browser review. No native production TDD applies because no Swift behavior changes. Native protected storage, actual discovery/usage, provider prices/registration, model execution, Apple cloud entitlement and scheduling are unrun.
