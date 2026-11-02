## ADDED Requirements

### Requirement: Durable local subscription owners
The application SHALL retain subscriptions in the accepted financial snapshot through a typed owner command. The owner SHALL retain its Subscription, recurrence rule and anchored dated terms, dated original-currency charges, declared service intervals, reporting currency and explicit review horizon. Owner creation, correction and tracking lifecycle SHALL use the current trusted full calculation basis, owner revision, original command identity and common retained review boundary. They SHALL not create an actual charge, account movement, payment evidence, merchant cancellation or autopayment authority.

#### Scenario: Save an annual forecast without creating cash effects
- **GIVEN** accepted original-currency cash500 and no subscription owner
- **WHEN** the person reviews one yearly subscription with charge120, one explicit anchor and declared annual terms
- **THEN** acceptance and relaunch preserve one owner and all typed dated identities, scheduled120 and normalized monthly10 remain separate from linked recorded actual0, and cash remains500
- **AND** an unknown charge remains a named calculation gap rather than a known zero

#### Scenario: Correct dated terms without replacing the original history
- **GIVEN** an accepted subscription and its dated charge and recurrence identities
- **WHEN** the person reviews a name or a price/schedule change with an explicit Apply from date, timezone and missing-day policy
- **THEN** the command captures the original owner and full basis, retains prior terms and identities, and changes only the declared later forecast
- **AND** cash and recorded events remain unchanged; stale scope, revisions or changed-payload retry reject before a new effect

#### Scenario: Persist local renewal pause resume and end
- **WHEN** the person reviews a pause interval, resumes from an explicit date, or ends local renewal tracking on a declared date
- **THEN** the accepted recurrence terms and detailed history preserve those dates and original owner identities across relaunch, and SubscriptionCostEngine supplies the resulting schedule and service normalization
- **AND** archived owners remain recoverable with their financial history; restoring tracking does not infer a merchant reactivation or payment
- **AND** the native command explains that local tracking does not pause, cancel or pay the merchant

#### Scenario: Keep source facts and outcome recovery
- **WHEN** subscription save fails, acknowledgement is unknown, another command changes the source, or the app restarts
- **THEN** retention and replay keep the original immutable command and full basis, failed persistence leaves the prior accepted snapshot intact, and receipt reconciliation produces no duplicate owner or cash effect
- **AND** native hidden mode masks retained names, original charge values and financial direction; current-format backup and private restore retain the typed owner with imported receipts as read-only provenance

#### Scenario: Retain an unknown original price currency without inferring a conversion
- **GIVEN** an unknown USD charge and EUR reporting currency
- **WHEN** the owner is reviewed, saved, relaunched, backed up or privately restored
- **THEN** every dated price term retains its explicitly selected original USD currency independently of its unknown amount and EUR reporting currency
- **AND** known monetary bounds must match that original currency; no value is relabeled or converted without accepted exchange evidence
- **AND** original and proposed owner state, price currency and declared service kind remain reviewable with exact retained source basis

#### Scenario: Retain the reviewed subscription clock and original state
- **WHEN** a local owner command is retained and the app restarts or its display timezone changes
- **THEN** the closed command retains the exact original and proposed plans, full trusted source basis, financial cutoff, captured timezone and preparation time
- **AND** recovery renders the same original and proposed dated facts and calculation cutoff without creating another command or using the current display clock
- **AND** a new dispatch checks the captured financial day, source generation and original owner; an exact already accepted receipt is resolved before date freshness, while store identity, principal and access remain required
- **AND** the retained envelope requires the same full basis as its subscription intent, and the payload digest includes the explicit original term currency and captured review clock
