## Why
A same-day edit retires the original subscription children; the generic removed-record guard rejects the reviewed correction.
## What Changes
Permit only exact existing subscription children to retain or acquire their captured reviewed retirement state. Preserve dispatch metadata time and the generic removal guard.
## Capabilities
### Modified Capabilities
- `planning-models`: Reviewed same-day subscription correction.
## Impact
Two Core handlers and real storage regression; no extra schema or financial clock rewrite.
