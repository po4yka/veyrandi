## ADDED Requirements

### Requirement: Record attachments

The record page SHALL add, show, and remove photos and PDF documents of up to 10 MB on this device. Adding or removing an attachment SHALL NOT change the record. Hidden mode SHALL hide attachments. A changed attachment body SHALL be reported as damaged.

#### Scenario: Remove an attachment

- **WHEN** the person removes the photo of a record
- **THEN** the photo is gone and the record and its amount do not change

#### Scenario: Keep the receipt image

- **WHEN** "Keep the image with the record" is on and the receipt card is saved
- **THEN** the saved record has the image as an attachment

### Requirement: AI cost and usage

Before a cloud request, the review SHALL show a dated estimate when the model list has prices, labeled as an estimate. After a request, the app SHALL show the usage and charge that the provider reported, and Ask AI SHALL keep them with the result.

#### Scenario: Estimate from the price list

- **WHEN** prices are 0.000001 and 0.000005 US dollars per token, the text has 300 characters, and the output limit is 1,000 tokens
- **THEN** the estimate is at most 0.0057 US dollars

### Requirement: Trip link of AI-assisted entry

Save selected SHALL link each saved record to the trip that Add was opened from. A failed link SHALL keep the record in Drafts and say so.

#### Scenario: Link fails

- **WHEN** a card is saved from a trip and the link cannot be saved
- **THEN** the record is saved, its draft stays in Drafts, and the review says that the link is not saved yet
