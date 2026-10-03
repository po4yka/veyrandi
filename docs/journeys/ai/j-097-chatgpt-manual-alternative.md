# J-097 — Continue when direct ChatGPT access is unavailable

Status: Planned. This is a future user journey, not verified runtime behavior.

## Goal and linked features

Continue financial work with a deliberate manual handoff or another approved provider path.

[F-160](../../features/ai/f-160-provider-selection.md), [F-187](../../features/ai/f-187-chatgpt-unavailable-alternatives.md), [F-184](../../features/ai/f-184-chatgpt-plan-eligibility.md), [F-186](../../features/ai/f-186-chatgpt-plan-inference-usage.md), [F-076](../../features/experience/f-076-ai-consent-usage.md).

## Preconditions

Direct access is unavailable because callback approval, application eligibility, permission, or plan capacity is missing. Synthetic local totals remain available.

## Main path

1. Inspect the specific unavailable state and continue opening local records and deterministic reports.
2. Choose a manual text handoff. Select a period and review the summary, removing identifiers and unrelated transactions.
3. Approve a local copy or export action. Open the destination yourself and decide whether to submit the text under that service's terms and usage conditions.
4. Return with an answer and save it only as a reviewed manual note, with its input period and manual origin visible.
5. If choosing another configured AI path instead, inspect its recipient, capability, billing source, and data consent before starting a separate request.

## Result

Local financial work continues without direct plan access. A manual answer is not a verified API run and cannot update records or initiate a payment automatically.

## Recovery and alternatives

Cancel before copying or exporting to keep the summary local. Clipboard or export failure sends nothing automatically. Do not scrape browser sessions, ChatGPT conversation history, cookies, or private application tokens to bypass missing support.

## Decisions

Define supported handoff surfaces, clipboard lifetime, note provenance, and paid-alternative approval. Manual use does not establish native integration eligibility.
