## Context

The direct Responses adapter and the reviewed Ask AI workflow already exist. The plan has a separate model catalog, funding policy and session lifecycle.

## Decisions

Use the public dynamic OAuth registration with S256 PKCE in a system browser and a loopback listener. Verify the identity and granted scopes before activating the session. Store credentials in device Keychain. Use a separate account-bound selection, reuse the event parser and apply local financial validation. Do not issue a second inference request after an uncertain result.

## Risks

Native browser return and real model schema support need live verification. A Simulator transport test cannot establish account eligibility.
