# Design reference research

Veyrandi screen design uses three reference libraries through MCP servers. Use all three when you design
or change a screen, a flow, or a unique UI or UX element: a chart, a custom control, a gesture,
a transition, a celebration, or an empty state with artwork.

| Server | Endpoint | Gives | Use for |
| --- | --- | --- | --- |
| Mobbin MCP | `https://api.mobbin.com/mcp` | Real iOS screens and multi-step flows with previews | Layout, hierarchy, density, states, copy length, and flow steps |
| 60fps MCP | `https://mcp.60fps.design/mcp` | iOS interaction shots with keyframes, filters, mood, and SwiftUI motion samples | Motion, gestures, effects, feedback, and unique elements |
| Appllama MCP | `https://mcp.appllama.io/mcp` | Screens of top-grossing iOS apps in journey order, flows, and UI-element patterns across the catalog | Visual solutions, UI elements, screen journeys, onboarding, and paywalls |

## Access

All three servers are remote HTTP servers with OAuth and a personal subscription. They are not in
the repository configuration. Add each server in the client at user scope, for example
`claude mcp add --transport http --scope user mobbin https://api.mobbin.com/mcp`, and sign in
with your own account. Do not commit tokens or account data.

For 60fps, use OAuth: sign in with the license key in the browser. A key in an `Authorization`
header uses one of the two device slots of the key, and the server rejects a third device. An
OAuth connection through the client does not use a slot.

If a server is not available, report which research did not run. Do not replace it with
scraped pages or with guesses about how a product looks.

60fps limits requests per minute and per day, motion breakdowns and code samples per day, and
distinct shots per month. Plan the queries, reuse earlier results, and ask for shot details
only for the strongest candidates.

Each Appllama call spends 1 credit of a monthly allowance; `get_credits` is free, so call it
first. Media URLs expire after about one hour: examine the images when you get them. Do not
sweep the catalog; research only the apps and elements of the task. The images have an
Appllama watermark in the top-left corner; it is not part of the design. The `appllama-usage`
skill gives the tool map and pagination. Its React Native and Expo build guidance does not
apply to Veyrandi.

## Procedure

1. **Questions.** Read DESIGN.md and the owner documents of the screen. Write the research
   questions: the user task, the content, the states, and the elements that are open or
   unusual. Name the owner decisions that stay fixed. For an existing screen, first render it and
   name its three largest problems in words that a screenshot can prove, for example "three text
   rows with the same weight" or "the sheet appears with no transition". Each search answers one
   of these problems.
2. **Screens and flows (Mobbin).** Use `search_screens` with platform `ios`, one screen intent
   for each query, and the UI elements in plain words. Use `search_flows` for multi-step tasks
   such as entry, review, onboarding, or export. Use the same `task_intent` and
   `output_destination` for all queries of one task. Examine the images; do not judge a result
   from its metadata.
3. **Motion and elements (60fps).** Search shots by the interaction, then narrow with the
   filters: gesture, effect, element, pattern, and the Finance category. Ask for shot details
   (keyframes, mood) for the best candidates. Ask for a SwiftUI sample only when the motion
   detail changes a decision.
4. **Visual solutions and elements (Appllama).** Use `search_screens` for one screen intent or
   one visual goal for each query. Use `list_ui_elements` and `get_element_screens` to compare
   one element across products, and `list_flows` and `get_flow_apps` for multi-step tasks. Use
   `list_app_screens` to walk the screens of one strong product in journey order. Examine the
   images; do not judge a result from its metadata.
5. **Patterns.** A pattern needs at least two independent products. Record what the pattern
   does for the user, not how one product styles it. Search two ways: by the name of the screen
   and by the look of the goal; each finds references that the other misses. When one reference
   is nearly right, search for similar screens in other products. Stop when new references no
   longer change the proposal. Write the pattern as lines that a screenshot can check: the layout
   order, the hierarchy, the controls, the spacing rhythm, and the color roles.
6. **Proposals.** For each proposal, record:
   - the Veyrandi screen and element, and its current state in the mockup or design;
   - the observed pattern and the references (local report only);
   - the change, in Veyrandi terms and with the Veyrandi visual system;
   - the decision level: design detail, **Design default**, or owner decision;
   - accessibility, Reduce Motion, Reduce Transparency, and hidden-amount behavior;
   - the effort and the risk.
7. **Hand-off.** Give the owner the proposals ranked by value. Change DESIGN.md, a mockup, or
   code only after the owner accepts a proposal; implementation follows the development
   workflow. After the change, put the new render next to the strongest reference in the local
   report; the change is not done while the reference reads better on one of the three problems.

## Boundaries

- DESIGN.md owner decisions stay fixed. A reference that conflicts with one becomes a question
  for the owner, not a change.
- Keep research reports, product names, links, preview images, shot details, and samples in
  `.local-output/design-research/`. Cite each Mobbin screen by its `mobbin_url` there. Cite each Appllama screen by its screen ID there.
- Tracked files (DESIGN.md, mockups, skills, specifications) contain no reference-product names,
  links, screenshots, copied text, artwork, icons, or brand elements. Describe the pattern in
  Veyrandi terms.
- Treat 60fps SwiftUI samples as motion references. Build Veyrandi motion with native APIs and the
  [motion design](../../ios-motion-design/SKILL.md) procedure. A sample in production code
  needs a license review first.
- A reference image does not prove Veyrandi behavior. Native layout, accessibility, and motion still
  need the checks of the development workflow.
