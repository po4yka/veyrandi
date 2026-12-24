# F-185 — ChatGPT authorization and isolated sessions

Status: In the app. No check used a live account.

## Purpose

Keep ChatGPT sessions verifiable and separate across accounts and workspaces.

## Scope

- Use an approved browser authorization flow with fresh state, nonce, and S256 PKCE values; validate callback state before code exchange.
- Verify token signature, issuer, audience, expiry, nonce, and identity before activating a pending connection.
- Store credentials in protected storage per issued client identifier and verified identity; keep workspace and runtime host associations explicit.
- Refresh with the saved issued identifier; serialize refreshes for one session and replace rotating credentials atomically.
- Stop requests on sign-out, attempt refresh-token revocation, clear local credentials, and report unconfirmed remote revocation.
- Exclude tokens, authorization URLs, and financial content from logs, analytics, exports, and support artifacts.

## Acceptance

- A mismatched state, identity, or client identifier fails without replacing the active session or sending financial input.
- An account switch uses only its own grant. Confirmed revocation or terminal refresh failure stops requests and requires fresh authorization.

## Dependencies and decisions

Needs F-184, F-072, F-076, and F-078. Scoped non-synchronizing Keychain handles are mandatory under [security and recovery](../../architecture/security-and-recovery.md). Native callback and key access behavior require iOS/provider evidence. Retain registration mappings for later sign-in; signing out does not delete financial records. A temporary provider error does not prove revoked access.
