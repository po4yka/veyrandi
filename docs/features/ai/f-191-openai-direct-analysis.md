# F-191 — Direct OpenAI API analysis

Status: Implemented without live-key checks (change `add-byok-cloud-ai`, in Git history).

## Purpose

Use the user's OpenAI API account with a visible recipient and billing identity.

## Scope

- Use OpenAI HTTPS, bearer authentication, and organization/project context when required.
- Plan new analysis around the Responses API; translate its typed output, tool calls, refusals, streaming events, and usage into the common analysis contract.
- Refresh available models through bounded model reads and validate required capabilities separately from catalog presence.
- Request disabled response storage where supported; explain that this does not remove abuse monitoring, caching, or feature-specific retention.
- Send only the approved context; keep numerical calculations in deterministic read-only tools and disable unapproved hosted tools or remote services.

## Acceptance

- A direct run identifies OpenAI, the exact requested and returned model, and account context before and after transmission.
- A rejected model or retention requirement stops the run with an explanation and preserves the draft; it cannot activate another provider or stored conversation.
- A refusal or incomplete stream cannot become a completed financial recommendation or change ledger data.

## Dependencies and decisions

Depends on F-160 through F-166, F-190, F-194, and F-195. API billing is separate from a ChatGPT plan. Regional hosts, model eligibility, and native credential architecture need review. Zero Data Retention needs provider approval and eligible features.
