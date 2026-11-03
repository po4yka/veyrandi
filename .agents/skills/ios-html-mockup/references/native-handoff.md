# Financial scenarios and native handoff

Use this reference when a screen displays financial values or a mockup is handed
off for native implementation. Keep one short handoff per artifact. Put it in a
companion Markdown file, such as `<artifact-name>.handoff.md`, beside the HTML.
Keep local exploration in `.local-output/`; track a requested deliverable with
its companion. A decision needed to understand the screen belongs in the app;
review notes, scenario selectors, and evidence labels belong outside it.

## Select financial examples

Read the relevant sections of [product decisions](../../../../docs/product-decisions.md),
[domain model](../../../../docs/domain-model.md), and
[data model](../../../../docs/data-model.md). Reuse the task's synthetic examples
across variants. Select only states that can change the answer; a small artifact
does not require the whole finance catalog.

| Affected boundary | Useful synthetic state | Expected presentation from current contracts |
| --- | --- | --- |
| Transfer and fee | Source EUR 500.00, destination EUR 100.00; transfer 100.00 with fee 2.00 | Source 398.00, destination 200.00, combined 598.00; expense is the fee 2.00, principal is no income or expense |
| Negative balance | Opening EUR 50.00, accepted expense 75.00 | Balance -25.00 and the deficit remain visible in normal mode |
| Currency conversion | EUR and USD account values, required rate missing | Show separate values and an incomplete combined total; a user-supplied rate needs an explicit basis |
| Subscription or plan | An unpaid renewal or an estimated purchase | Due/planned meaning is distinct from an actual payment; the intention alone leaves accepted cash unchanged |
| Investment | A dated asset quote or valuation | Estimated value and quote freshness remain distinct from received cash |
| AI review | Suggested operation awaiting review | Proposal state, selected effects, and confirmation are distinct; no accepted balance effect yet |
| Save and recovery | Draft complete, durable save fails | Preserve entered data and recovery actions; no saved success or accepted balance change |
| Hidden presentation | The same affected states with hidden values | Hide amounts and derived cues in labels, charts, menus, and accessible text; follow the active-entry exception in DESIGN.md |

Treat each row as specification input, not proof that the app implements the flow.
Use the current financial date, original currencies, reporting currency, and
accepted rate basis. Show missing coverage explicitly. When locale affects the
question, compare EN/RU labels and separators without changing currency identity
or stored date meaning. For hidden states, consult
[DESIGN.md](../../../../DESIGN.md) and [privacy](../../ios-privacy/SKILL.md).

Store money, rates, and quantities as canonical decimal strings in presentation
fixtures, with currency codes and units. Use independently worked expected
values. For interactive examples, select checked state results or use an exact
calculation with the documented rounding policy. JavaScript `Number` arithmetic
is not financial correctness evidence. Approximate chart coordinates may use
floating point; they must not become money values or expected totals.

For the transfer row, work the result independently:
`500.00 - 100.00 - 2.00 = 398.00`, `100.00 + 100.00 = 200.00`,
`398.00 + 200.00 = 598.00`. The initial 600.00 decreases by the fee once.
A failed save preserves the initial accepted values. Record this expected result
before using it in a native test; the mockup's displayed total is not its oracle.

## Handoff form

Fill the following fields with concrete sources and results. Use `not applicable`
with a reason or `unrun` where appropriate. Do not invent scenario IDs, test
names, or an observed result to complete the form.

| Field | Required content |
| --- | --- |
| Artifact and question | HTML path, fidelity, user journey, and unresolved question |
| Sources | Owning feature/journey documents, relevant OpenSpec requirements and scenarios, and accepted design decisions |
| Components | Selected native components from [native-component-map.md](native-component-map.md), custom choices with reasons, minimum OS, and availability questions |
| States and transitions | Actions, visible outcomes, input/draft ownership, dismissal, failures, and what is simulated |
| Navigation | For each page, sheet, and cover: what opens it, its presentation, what Back, Close, and the edge swipe do, and each one-way step, under the [navigation contract](../../../../docs/design/spec/03-information-architecture.md#navigation-contract) |
| Data and expectations | Synthetic inputs, exact results, date/currency/rate basis, missing inputs, and privacy states |
| Decisions | Accepted structure, remaining questions, measured values, estimates, and assets with licenses |
| Browser evidence | Actual renders inspected, actions exercised, environments, results, and evidence paths |
| Native validation plan | Selected scenario-to-check mapping, proposed checks, unrun checks, and any native prototype question |
| Behavior and coverage | Affected public behavior, independent expected results, adequate existing coverage, and any gap that needs a new or extended check |

If no OpenSpec change exists yet, name the owning contract and identify the
proposal as future work. A mockup request does not authorize production integration.
Before changing behavior, follow the
[development workflow](../../../../docs/development-workflow.md) to create or
update and strictly validate the bounded change. Select coverage using
[test value](../../../../docs/testing.md#test-value) and execution through
[local acceptance](../../../../docs/testing.md#select-local-checks). Record actual
commands, results, and material gaps in the change's `evidence.md`; the handoff
links to it. Design-only work identifies proposed checks without claiming they ran.

## Map scenarios to native checks

[docs/testing.md](../../../../docs/testing.md) owns frameworks, commands, local
lane selection, and baseline review. Use the four layers for the boundaries they
can establish; select local execution by risk rather than requiring each layer
for every edit. Broad app changes and normal CI retain the full Simulator gate.

| Layer | Boundary | Transfer example: proposed check |
| --- | --- | --- |
| Unit: Swift Testing | Exact business rules and failure outcomes through a public interface | Principal balances between accounts, fee occurs once, and combined cash is 598.00 |
| UI: XCTest/XCUIAutomation | Actions, input, visible states, and recovery controls | Review shows both accounts and fee; save failure keeps the draft and offers recovery |
| E2E: XCTest/XCUIAutomation | Installed app, durable effects, retry, and lifecycle | Accepted transfer remains after relaunch; retry creates no second effect; failed save creates none |
| Screenshot: SnapshotTesting | Stable approved native appearance | Compare affected review, error, and hidden layouts with reviewed baselines when they have regression risk |

For each affected scenario, name the planned public check and state whether it is
proposed, implemented, run, or blocked. Several scenarios may share a check. HTML
actions and renders establish only browser behavior. Native screenshots establish
appearance; they do not establish durable writes, VoiceOver, or motion behavior.
Baseline recording creates candidates and cannot count as comparison acceptance.

For the example, check existing coverage of the public transfer command's exact
account effects and single fee against the independently worked values. Add or
extend a check only if a relevant gap remains.
Review [native prototype](../../ios-ui-prototype/SKILL.md),
[accessibility](../../ios-accessibility/SKILL.md), and
[motion design](../../ios-motion-design/SKILL.md) only for questions that need them.
Keep all persistent test stores synthetic and current-format under the root
pre-release policy.
