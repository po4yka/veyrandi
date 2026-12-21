# ChatGPT plan access for Ask AI

The integration uses a Safari browser sheet and an HTTP listener bound to the
device loopback address. It supports one connected account for text in Ask AI.
OpenAI receives the selected context and associates usage with that account.
The device stores rotating credentials in Keychain. Financial history uses a
local credential handle. See the implementation checks (change `connect-chatgpt-plan`, Git history)
for native and account acceptance.

## Confirmed provider capability

Sign in with ChatGPT supports account identity and a separate permission to use
an eligible ChatGPT plan for AI requests. Current official documentation includes
Plus and Pro plan use through eligible Responses API requests, with included
usage or available credits. An API key is not required for the documented
open-source flow. The earlier assumption that a personal ChatGPT subscription
can never support a third-party API request is therefore incorrect. This does
not make every API request or application eligible. [Quickstart](https://developers.openai.com/siwc/quickstart),
[official implementation article](https://developers.openai.com/cookbook/articles/sign-in-with-chatgpt).

Identity scopes do not grant inference permission, access to an API key, or
access to ChatGPT conversations. The user guide also excludes ChatGPT memories.
Application financial context remains a separately selected input with its own
consent and privacy controls. A sign-in badge proves neither permission nor a
completed model request. [Quickstart](https://developers.openai.com/siwc/quickstart),
[user guide](https://learn.chatgpt.com/docs/sign-in-with-chatgpt).

## Conditional application and native access

The published plan-use path covers open-source and locally hosted applications.
Commercial identity sign-in is a limited trial for selected partners; paid or
remotely hosted plan-use applications must request access. The implementation
article also describes selected private applications.

**Owner decision (2026-12-21):** Veyrandi uses the published plan-use path in
its App Store distribution. Its source code is public
(<https://github.com/po4yka/veyrandi>, PolyForm Noncommercial License 1.0.0).
The app runs locally: it has no server of its own, and each plan request goes
from the device directly to OpenAI. The app is free and sells no AI access. If
Veyrandi adds a paid feature for this route or a server between the device and
OpenAI, request access before that release. [Plan-use overview](https://developers.openai.com/siwc/token-sharing-open-source),
[client access](https://developers.openai.com/siwc/request-client-id),
[implementation article](https://developers.openai.com/cookbook/articles/sign-in-with-chatgpt).

The documented dynamic flow uses an HTTP callback on `127.0.0.1`; subsequent
sign-ins can change its port while retaining its scheme, host, and path. It does
not document a custom scheme or universal-link alternative for native iOS.
Website identity documentation requires registered callbacks and describes a
different integration contract. The reviewed SDK example uses Electron and
Node.js. Veyrandi implements the loopback flow with native Apple APIs. The
implementation checks record which steps ran on iOS and which steps need a
live OpenAI account. [Plan authorization](https://developers.openai.com/siwc/token-sharing-open-source/sign-in),
[website identity](https://developers.openai.com/siwc/website),
[implementation article](https://developers.openai.com/cookbook/articles/sign-in-with-chatgpt).

## Authorization and session boundary

For the documented dynamic route, `dynamic_agent_client` is an initial bootstrap,
not the identifier used for token exchange or renewal. Authorization issues a
client identifier bound to the authenticated user and selected workspace. A
stable host identifier describes the runtime; it is separate from identity and
is not proof of possession. Multiple hosts can share one registration's settings
and limits. [Overview](https://developers.openai.com/siwc/token-sharing-open-source),
[authorization](https://developers.openai.com/siwc/token-sharing-open-source/sign-in).

Every authorization needs fresh state, nonce, and S256 PKCE. Validate the
callback and ID token, including issuer, audience, signature, expiry, and nonce.
The granted `chatgpt.tokens.use.direct` scope is required for plan inference;
requested scopes alone are insufficient. Keep pending sign-in separate from the
active verified session. Never copy cookies, another application's credentials,
or an internal unregistered client identifier. [Authorization](https://developers.openai.com/siwc/token-sharing-open-source/sign-in).

Sessions need protected credentials isolated by issued client and verified
identity, with workspace association retained. Serialize refreshes and replace
rotating credentials atomically. Disconnect stops requests, attempts renewable
session revocation, and clears local credentials. Report unconfirmed remote
revocation; local clearing alone does not prove it. The provider supplies no
disconnect push notification in this contract. [Sessions](https://developers.openai.com/siwc/token-sharing-open-source/profiles-and-sessions),
[recovery](https://developers.openai.com/siwc/token-sharing-open-source/errors-and-recovery).

## Requests, capabilities, and billing

Discover models with the selected account's OAuth token. A listed model is a
selection candidate, not proof that a particular request will succeed. Submit to
the public Responses route, await `response.completed`, and retain failed or
interrupted streams as incomplete. Usage-limit errors can arrive after streaming
starts. [Models and inference](https://developers.openai.com/siwc/token-sharing-open-source/models-and-inference).

Current preview requests require `store:false`, `stream:true`, full required
context in the input array, and supported developer instructions. HTTP history
does not use `previous_response_id`. Unsupported fields include `temperature`
and `max_output_tokens`. Audio/video, the Files upload and transcription APIs,
hosted connectors/MCP, file search, Code Interpreter, image generation, tool
search, and native computer use are unsupported. Text, image, or file inputs
still depend on the selected model. Recheck this contract before mapping receipt,
voice, import, or analysis features to this route. [Preview limitations](https://developers.openai.com/siwc/token-sharing-open-source/preview-limitations).

Plan use shares existing allowance; it adds none. Plus has a shared five-hour
plan-use limit across applications; the documented Pro condition differs. User
app caps are not reserved allowance. Show the actual usage source and Manage
usage. Standard API billing and any application fee remain separate choices:
never change to a paid path or purchase credits after a plan error without fresh
selection and approval. Do not invent remaining capacity or reset times from a
generic failure. [Sessions](https://developers.openai.com/siwc/token-sharing-open-source/profiles-and-sessions),
[user guide](https://learn.chatgpt.com/docs/sign-in-with-chatgpt),
[UI guidance](https://developers.openai.com/siwc/ui-ux-guidelines),
[recovery](https://developers.openai.com/siwc/token-sharing-open-source/errors-and-recovery).

## Scope in Veyrandi

In AI analysis settings, select ChatGPT, connect an account, choose a model
and select **Use ChatGPT for Ask AI**. Review the question and the selected
financial context before sending. OpenAI receives the approved text directly
from the device. The [product decisions](../product-decisions.md) exclude an
operator server. Receipt capture, voice input and import do not use this
connection. Disconnect in AI analysis settings to stop using the account on
this device.
