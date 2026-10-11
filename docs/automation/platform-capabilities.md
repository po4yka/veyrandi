# Shortcuts platform eligibility and source contracts

Status: Planned. Sources checked 2026-10-03. Availability is documentation
evidence; device execution and exact event payloads were not tested.

## System changes in iOS 27

The dated Apple release identifies these changes. The WWDC26 chapter summary
contains an inconsistent iOS 26 label; the September release and versioned 27
guide establish the new-trigger classification. Do not derive API introduction
from a current article or session year alone. [Release, September 29](https://support.apple.com/en-us/149045),
[versioned event guide](https://support.apple.com/guide/shortcuts/event-triggers-apd932ff833f/10.0/ios/27),
[WWDC26 Shortcuts](https://developer.apple.com/videos/play/wwdc2026/310/).

| System capability | Proposed finance use | Evidence boundary |
| --- | --- | --- |
| Notification trigger | Selected bank-app alert to capture/review | Source app and Message/Subtitle/Title filters are documented; exact forwarded fields are not established |
| Screenshot trigger | Receipt or purchase image into review | Destination options include Photos, Files, Clipboard; actual input, source attribution, and permission require tests |
| Keyboard trigger | Open a reconciliation workspace | Connection/disconnection is context, not spending evidence |
| Persistent and global storage | Defaults, bounded checkpoints, stored references | Cross-device state does not replace ledger storage or atomic replay control |
| Embedded, shared, synchronized automations | Reusable capture recipes | Receiving-device automations arrive disabled; rebind access and destinations |
| Natural-language editing and summaries | Build and inspect a finance shortcut | Generated actions need review; hardware/language eligibility applies |
| Enhanced model action, web retrieval, transcript inspection | Explain selected report entities; inspect synthetic exposure | Separate system model route, recipients, quotas, and debug copies |
| Selected text, richer on-screen output, OCR tables/lists, QR-file input | Selected evidence into drafts | Content recognition does not validate payment, rates, or codes |

Storage and model transcript behavior are demonstrated in the developer session.
The receiving-device activation condition comes from the versioned guide, which
qualifies the broad synchronization release statement. Older 26 automations were
device-specific. [Storage/model session](https://developer.apple.com/videos/play/wwdc2026/310/),
[27 automation introduction](https://support.apple.com/guide/shortcuts/intro-to-automation-shortcuts-apd690170742/10.0/ios/27),
[26 introduction](https://support.apple.com/en-gb/guide/shortcuts/apd690170742/9.0/ios/26).

Other reviewed 27 system changes can assist user recipes: conditional branches,
Markdown note output, sender-filtered message lookup, message/list management,
home/work location and travel-route options, and an XL shortcut widget on eligible
surfaces. These remain user-selected system steps, not new app permissions.
Photo management, VPN lookup, volume controls, and Ethernet details justify no
new finance feature. The release does not establish XL availability on every
iPhone. [Complete release inventory](https://support.apple.com/en-us/149045).

## Existing trigger routes and unproved fields

Wallet's documented Transaction trigger selects a card and reacts to its tap.
The guide does not specify a complete amount/currency/merchant/status schema or
universal online, in-app, or Watch coverage. Treat each route separately; it
does not fetch bank history. [Transaction guide](https://support.apple.com/guide/shortcuts/transaction-triggers-apd65c67538a/10.0/ios/27).

The Transaction trigger can time out, and it can run for a payment that the
issuer declines, so a run is not proof of a completed payment. An app that
reacts to it shows a draft marked "Not confirmed" and leaves totals unchanged
until the user accepts an actual. Both limits need device evidence.

The "App is opened" personal automation trigger runs a selected shortcut when a
chosen app opens. A shortcut can open a review in this app or run an App Intent
such as a purchase check. The trigger does not prove a purchase, and the app
cannot create or enable it: the user sets it up in Shortcuts. Availability, the
choice of apps, and whether the system asks before running vary by iOS version
and setting, so the user may need to confirm each run. It cannot stop the opened
app. This note comes from product planning, not from the guides cited above, and
needs device evidence before activation.

Email and Message triggers support source/content filters. Separately selected
message searches can retrieve matching content; neither trigger proves complete
history or gives the app a general inbox API. [Communication guide](https://support.apple.com/guide/shortcuts/communication-triggers-apdd711f9dff/10.0/ios/27).

The Notification trigger permits user-configured forwarding, while ordinary
`UNUserNotificationCenter` delivered-notification access remains restricted to
the calling app and still-visible alerts. No cross-app archive follows from it.
Unknowns include redacted/truncated bodies, grouping, suppression, retries,
Watch-only delivery, and locked input availability. [Own-app notification API](https://developer.apple.com/documentation/usernotifications/unusernotificationcenter/getdeliverednotifications(completionhandler:)).

## User-initiated URL handoff

The documented URL scheme can run an existing named shortcut from another app,
accept optional text or clipboard input, and open the shortcut editor. This route
already appears in the iOS 26 guide; it is separate from the new widget-only
`RunSystemShortcutIntent`. It does not establish a silent runner, graph inspection,
or an API to create and enable personal triggers. [Run by URL](https://support.apple.com/guide/shortcuts/run-a-shortcut-from-a-url-apd624386f42/10.0/ios/27),
[open or edit](https://support.apple.com/guide/shortcuts/open-create-and-run-a-shortcut-apda283236d7/10.0/ios/27),
[26 callback guide](https://support.apple.com/guide/shortcuts/use-x-callback-url-apdcd7f20a6f/9.0/ios/26).

`x-callback-url` supports success, cancellation, and error destinations; success
may return result text. These describe workflow return, not verified financial
commit or authenticated source identity. F-237 requires a reviewed foreground
handoff, minimal input, safe encoding, callback validation, and app-owned state
resolution. Missing return stays unknown. [Callback contract](https://support.apple.com/guide/shortcuts/use-x-callback-url-apdcd7f20a6f/10.0/ios/27).

## Exact App Intents availability

Current Apple symbol metadata was checked through official DocC references.
These are adapter candidates; none is implemented.

| API group | iOS introduction | Finance boundary |
| --- | --- | --- |
| [AppIntent](https://developer.apple.com/documentation/appintents/appintent), [AppEntity](https://developer.apple.com/documentation/appintents/appentity), [EntityQuery](https://developer.apple.com/documentation/appintents/entityquery), [results](https://developer.apple.com/documentation/appintents/intentresult), [files](https://developer.apple.com/documentation/appintents/intentfile), [AppShortcutsProvider](https://developer.apple.com/documentation/appintents/appshortcutsprovider) | 16.0 | Established typed actions and content; no payment authority |
| [supportedModes](https://developer.apple.com/documentation/appintents/appintent/supportedmodes), [UndoableIntent](https://developer.apple.com/documentation/appintents/undoableintent), [SnippetIntent](https://developer.apple.com/documentation/appintents/snippetintent) | 26.0 | Execution preference, genuine local undo, read-only snippet rendering |
| [CancellableIntent](https://developer.apple.com/documentation/appintents/cancellableintent), [IntentValueRepresentation](https://developer.apple.com/documentation/appintents/intentvaluerepresentation) | 26.4 | Cancellation/conversion need guards at the 26.0 deployment floor |
| [SyncableEntity](https://developer.apple.com/documentation/appintents/syncableentity), [identifiers](https://developer.apple.com/documentation/appintents/syncableentityidentifier) | 27.0 | Consistent references, not synchronization of finance data |
| [OwnershipProvidingEntity](https://developer.apple.com/documentation/appintents/ownershipprovidingentity), [EntityOwnership](https://developer.apple.com/documentation/appintents/entityownership) | 27.0 | Shared/public context for system confirmation, not an access-control list |
| [EntityCollection](https://developer.apple.com/documentation/appintents/entitycollection), [AppUnionValue](https://developer.apple.com/documentation/appintents/appunionvalue) | 27.0 | Lazy selection and richer parameter choices, not atomic writes |
| [allowedExecutionTargets](https://developer.apple.com/documentation/appintents/appintent/allowedexecutiontargets), [IntentExecutionTargets](https://developer.apple.com/documentation/appintents/intentexecutiontargets) | 27.0 | Select eligible app/intent/widget processes, not model recipients or another device |
| [LongRunningIntent](https://developer.apple.com/documentation/appintents/longrunningintent) | 27.0 | Bounded extended work with progress; system can refuse or cancel |
| [SystemShortcut](https://developer.apple.com/documentation/appintents/systemshortcut), [RunSystemShortcutIntent](https://developer.apple.com/documentation/appintents/runsystemshortcutintent) | 27.0 | Opaque user-selected shortcut through widget Button(intent:) only |
| [IndexedEntityQuery](https://developer.apple.com/documentation/appintents/indexedentityquery), [display lookup](https://developer.apple.com/documentation/appintents/entityquery/displayrepresentations(for:)) | 27.0 | Spotlight repair callbacks and minimal display lookup; authorization remains app-owned |
| [Notification appEntityIdentifiers](https://developer.apple.com/documentation/usernotifications/unmutablenotificationcontent/appentityidentifiers) | 27.0 | Context for the app's own notification; no third-party notification access |
| [localized AppIntentError](https://developer.apple.com/documentation/appintents/appintenterror/init(description:)) | 27.0 | Localized typed error description, not successful recovery |
| [AppIntentsTesting](https://developer.apple.com/documentation/appintentstesting) | 27.0 | System intent integration checks; not voice/trigger/device acceptance |

## Siri fit, source conflicts, and runtime gates

On-screen annotations and action donation predate 27, although new Siri behavior
can use them. Expose only intended, visible, permission-checked finance entities;
masking in the UI must also protect system display data. The reviewed schema
catalog has no finance domain. Custom finance shortcuts remain possible; do not
disguise them as unrelated schemas or promise general Siri AI finance planning.
`RelevantEntities` is documented for media/workout suggestions, not general bills.
[Siri integration](https://developer.apple.com/videos/play/wwdc2026/240/),
[system context](https://developer.apple.com/videos/play/wwdc2026/343/),
[schema catalog](https://developer.apple.com/documentation/appintents/app-schema-domains),
[relevance API](https://developer.apple.com/documentation/appintents/relevantentities).

Apple's current release states initial English/beta/regional Siri AI limits and
variable daily limits for some cloud intelligence features. Model actions cannot
be called universally offline, unlimited, or Russian-ready. Current release notes
also constrain cumulative entity data to 10 MB, identify numeric union-picker
ambiguity and natural-language edit issues, and mark several older beta problems
fixed. Exact SDK/runtime checks must use the current body rather than cached
beta snippets. Duration/PersonNameComponents parameter support is announced in
WWDC26; exact conformance still needs SDK verification before adoption.
[Current OS release notes](https://developer.apple.com/documentation/ios-ipados-release-notes/ios-ipados-27-release-notes),
[parameter session](https://developer.apple.com/videos/play/wwdc2026/345/),
[system intelligence eligibility](https://support.apple.com/en-us/149045).

Automatic-run settings, action authentication, protected storage, and required
foreground UI are separate gates. The current automatic-run guide omits the new
three trigger types from its list: do not infer either guaranteed locked execution
or universal prohibition. Validate the exact route and settings on the supported
device. No published setup page proves complete delivery or a completed save.
[27 automation execution](https://support.apple.com/guide/shortcuts/add-automations-apdfbdbd7123/10.0/ios/27).
