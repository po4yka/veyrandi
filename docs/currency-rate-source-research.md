# Currency rate source research

Research date: 2026-10-04. Priority currencies: USD, EUR, RUB and GEL.
Target markets: EU, US, RF and Georgia. This report records research and
engineering recommendations. It does not approve data rights, activate a
provider, or implement a network adapter.

## Result and recommendation

The app can obtain rates through direct HTTPS requests from the device.
A Veyrandi server is not needed for the public sources below. Use two
separate source classes: daily reference rates for estimates and reports, and
bank or transaction evidence for the actual conversion of money.

Recommended candidates:

1. Frankfurter v2 for broad daily coverage through one public JSON API. Use a
   named provider when an official reference rate is required. Its default
   blended result is a separate estimate source.
2. Direct National Bank of Georgia (NBG), Bank of Russia (CBR), and European
   Central Bank (ECB) adapters for named official sources and independent access.
   NBG and CBR each cover all four priority currencies in one rate table.
3. ExchangeRate-API Open Access as an optional daily estimate fallback, subject
   to attribution and the restrictions on data redistribution.
4. Optional user connections to a paid API for more frequent updates or extra
   historical coverage. A shared publisher API key in the app is prohibited by
   the [product decisions](product-decisions.md).

These are candidate routes. Data rights and release acceptance remain open as
specified below. No paid service was selected or purchased.

## Public sources

| Source | Priority coverage | Update and history | Direct access | Main limit |
| --- | --- | --- | --- | --- |
| [NBG](https://nbg.gov.ge/en/monetary-policy/currency) | USD, EUR and RUB against GEL; all six pairs can be derived | Business-day publication; dated queries | Public HTTPS JSON, no key in observed requests | Official reference, not a customer exchange offer; FX feed reuse rights need confirmation |
| [CBR](https://www.cbr.ru/currency_base/daily/) | USD, EUR and GEL against RUB; all six pairs can be derived | Official effective dates; historical XML queries | Public HTTPS XML, no key in observed requests | Site terms need clarification for commercial app use |
| [ECB](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.en.html) | EUR/USD and many other EUR pairs; no current RUB or GEL | Normally about 16:00 CET on working days except TARGET closure days; historical downloads | Public XML/CSV and SDMX API | RUB suspended; reference rates are for information |
| [Frankfurter v2](https://frankfurter.dev/) | Live response included USD/EUR, USD/RUB and USD/GEL | Mostly daily; date and date-range queries | Public JSON, CSV, NDJSON; no key | Blended results have several underlying dates and sources; provider terms still apply |
| [ExchangeRate-API Open Access](https://www.exchangerate-api.com/docs/free) | Live USD table contained EUR, RUB and GEL | Daily latest table; history is a separate paid route | Public JSON; no key | Attribution required; redistribution prohibited; rate limits apply |

Counts are not coverage guarantees. Frankfurter documents 223 currencies from
104 providers, with history that starts at different dates for each source and
currency. The observed ExchangeRate-API response contained 166 currency codes.
The ECB XML contained 29 quote currencies; NBG contained 42; CBR contained 54.
These counts refer to different datasets and are not equivalent measures of
current usable pairs. [Frankfurter documentation](https://frankfurter.dev/),
[ExchangeRate-API supported codes](https://www.exchangerate-api.com/docs/supported-currencies).

## Endpoints and date semantics

### National Bank of Georgia

```text
https://nbg.gov.ge/gw/api/ct/monetarypolicy/currencies/en/json
https://nbg.gov.ge/gw/api/ct/monetarypolicy/currencies/en/json/?date=2024-01-01
```

Use the returned quantity and GEL rate, not the currency code alone. In the
observed table, USD and EUR had quantity 1, while RUB had quantity 100. Divide
the rate by the quantity before conversion. The NBG publishes a next-day
official rate on business days no later than 17:00, on the Asia/Tbilisi calendar.
Historical and weekend queries can
return the last effective table rather than the requested calendar date.
[NBG rate page](https://nbg.gov.ge/en/monetary-policy/currency),
[methodology](https://nbg.gov.ge/en/page/foreign-exchange-market).

The observed JSON contained date strings with a `Z` suffix. Their apparent
publication time did not match the stated local publication hour. Preserve the
raw fields and effective calendar date. Confirm the endpoint's timestamp
semantics before using them as UTC publication instants.
The integration takes the written calendar day of `validFromDate` (or the batch `date`) without a time zone shift
and keeps the item `date` text as the raw date. A test pins this for a non-midnight value such as
`2026-10-02T20:00:00.000Z`.

### Bank of Russia

```text
https://www.cbr.ru/scripts/XML_daily.asp
https://www.cbr.ru/scripts/XML_daily.asp?date_req=01/01/2024
https://www.cbr.ru/scripts/XML_dynamic.asp?date_req1=01/01/2024&date_req2=31/01/2024&VAL_NM_RQ=R01235
```

Daily XML contains `CharCode`, `Nominal` and `Value`. The rate is RUB for
`Nominal` units of foreign currency. Read the XML encoding and decimal comma
correctly. Rates set on a working day take effect the next calendar day and
remain valid until the next rate. The document's date is the effective rate date, not the device's
request date. Use the CBR currency directory to obtain historical series IDs;
do not infer them from ISO codes. [CBR XML services](https://www.cbr.ru/development/sxml/),
[effective-date rule](https://www.cbr.ru/Reception/TopicalMessage/Page/2656).

### European Central Bank

```text
https://www.ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml
https://www.ecb.europa.eu/stats/eurofxref/eurofxref-hist-90d.xml
https://www.ecb.europa.eu/stats/eurofxref/eurofxref-hist.xml
https://data-api.ecb.europa.eu/service/data/EXR/D.USD.EUR.SP00.A?lastNObservations=1&format=csvdata
```

ECB quotes use EUR as the base. Its SDMX API supports date windows and revision
queries. The last EUR/RUB reference rate was published on 2022-03-01;
publication remains suspended. The current EUR table has no GEL. ECB therefore
cannot be the sole source for this app. [ECB downloads](https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.en.html),
[API guide](https://data.ecb.europa.eu/help/api/data),
[RUB suspension](https://www.ecb.europa.eu/services/using-our-site/technical-updates/html/ecb.technical_update220302.en.html).

### Frankfurter v2

```text
https://api.frankfurter.dev/v2/rates?base=USD&quotes=EUR,RUB,GEL&expand=providers
https://api.frankfurter.dev/v2/rates?base=USD&quotes=EUR,RUB,GEL&date=2024-05-15
https://api.frankfurter.dev/v2/providers/nbg/rates
https://api.frankfurter.dev/v2/providers/cbr/rates
https://api.frankfurter.dev/v2/providers/ecb/rates
https://api.frankfurter.dev/v2/currencies
https://api.frankfurter.dev/v2/providers
```

Use the v2 API. A description of the older ECB-only API is not a current
coverage statement. The service has no stated daily or monthly quota but has
abuse limits. Provider routes avoid the default blend. `expand=providers`
exposes the underlying rates and their dates. Do not use an aggregate's date
as the publication date of every constituent. The age of a blended rate is the
oldest date of its non-excluded constituents, so a blend is no fresher than its
stalest input. [API documentation](https://frankfurter.dev/),
[NBG coverage](https://frankfurter.dev/providers/nbg/),
[CBR coverage](https://frankfurter.dev/providers/cbr/).

### ExchangeRate-API Open Access

```text
https://open.er-api.com/v6/latest/USD
```

The response includes the last and next update times. Cache a table and derive
pairs locally. This endpoint does not supply historical observations. It needs
visible provider attribution where its rates are used. The provider permits
commercial conversion and end-use caching, but prohibits redistribution and
programmatic access to its data through another product. Whether retained
rate evidence in exports, shared spaces or iCloud fits end use needs explicit
confirmation. [Open endpoint](https://www.exchangerate-api.com/docs/free),
[terms](https://www.exchangerate-api.com/terms),
[historical route](https://www.exchangerate-api.com/docs/overview).

## Paid global sources

Prices below were observed on 2026-10-04 for monthly billing. They can change.
These APIs list all four priority currencies, but their paid rate endpoints
were not called. Catalog coverage does not prove each historical pair/date.
[Open Exchange Rates catalog](https://openexchangerates.org/api/currencies.json),
[currencyapi catalog](https://currencyapi.com/currencies/),
[ExchangeRate-API catalog](https://www.exchangerate-api.com/docs/supported-currencies).

| Provider | Selected plans: price, refresh, monthly requests | History and selection limit |
| --- | --- | --- |
| [ExchangeRate-API](https://www.exchangerate-api.com/) | Pro: USD 10, hourly, 30,000; Business: USD 30, five minutes, 125,000 | [History contract](https://www.exchangerate-api.com/docs/historical-data-requests): full supported coverage from 2021; older subset excludes RUB/GEL. History is documented as paid |
| [Open Exchange Rates](https://openexchangerates.org/signup) | Developer: USD 12, hourly, 10,000; Enterprise: USD 47, 30 minutes, 100,000; Unlimited: USD 97, five minutes, unlimited | [Plan guide](https://support.openexchangerates.org/article/69-plans-pricing-guide) states history from 1999; RUB/GEL start dates unverified |
| [currencyapi.com](https://currencyapi.com/pricing/) | Small: USD 9.99, hourly, 15,000; Medium: USD 39.99, 60 seconds, 600,000; VAT excluded | [Homepage](https://currencyapi.com/) states history from 1999; RUB/GEL start dates unverified; Free is private-use only |

The ExchangeRate-API historical response has no timestamp. It carries `year`,
`month` and `day` next to `base_code` and `conversion_rates`, and the
integration reads the date from those fields and rejects a response for another
day. The test fixture follows that documented shape.

Ordinary ExchangeRate-API and Open Exchange Rates data are representative
midpoint rates, not executable bank prices. Open Exchange Rates separately
offers a VIP product with bid/ask and intraday features; these are not ordinary
plan capabilities. The exact quote methodology for currencyapi.com's normal
endpoint was not established. [ExchangeRate-API data](https://www.exchangerate-api.com/),
[Open Exchange Rates FAQ](https://openexchangerates.org/faq),
[currencyapi latest response](https://currencyapi.com/docs/latest/).

Open Exchange Rates' paid agreement requires a business customer. Do not assume
that a private user's paid key is an eligible route without clarification.
Its documentation acknowledges public-client key exposure, while its terms
require credential confidentiality. Commercial access and safe publisher-key
distribution are separate questions. [Authentication](https://docs.openexchangerates.org/reference/authentication),
[terms](https://openexchangerates.org/terms),
[paid agreement](https://openexchangerates.org/services-agreement/).

currencyapi recommends an authentication header. This reduces URL-log exposure,
but cannot keep a shared secret inside a distributed app. Its commercial plans
do not by themselves establish rights for exports, permanent observations or
shared-space sync. [Authentication](https://currencyapi.com/docs/authentication/),
[terms](https://currencyapi.com/terms-of-service/).

Under the accepted architecture, a user-owned key can be a candidate if the
provider permits that user's direct mobile use. An app-funded paid connection
needs provider-supported native credentials and provider-enforced spending
controls. No such app-funded mechanism was verified for these providers.
Do not solve that gap with an embedded publisher key or an application proxy.

Without a server cache, quota use grows with devices. For example, 1,000 devices
with one daily request for 30 days need 30,000 requests before history or retries.
This is an engineering estimate. Fetch one table, derive pairs locally and use
the provider's next-update time when available. Payment eligibility and access
from RF were not verified.

Source conflict: ExchangeRate-API's home page lists history under Free, while
the historical endpoint documentation requires a paid plan. Plan against the
endpoint contract and confirm the offer before purchase. Do not reuse old
descriptions of exchangerate.host as a keyless ECB API: its current
[official documentation](https://docs.apilayer.com/Exchangerate/docs/api-documentation)
requires an access key.

## US official and bank-specific alternatives

Federal Reserve H.10 contains daily major-currency observations but publishes
the previous week's data. Its current bilateral table includes EUR but not RUB
or GEL. US Treasury reporting rates are quarterly and explicitly are not
current exchange rates. Both can serve a named historical/reporting use case;
neither is a good default for current four-currency conversion.
[H.10 methodology](https://www.federalreserve.gov/releases/h10/about.htm),
[current table](https://www.federalreserve.gov/releases/h10/current/),
[Treasury methodology](https://fiscal.treasury.gov/reports-statements/treasury-reporting-rates-exchange).

Veyrandi has no Federal Reserve adapter. The adapter for the Data Download Program was removed on 2026-11-18: the download endpoint returned an empty body to each request form that was tried, and the H.10 release page (read on 2026-11-18) says that the preformatted data packages are retired on 31 March 2027 and the Data Download Program page is removed on 1 July 2027. The page names two replacements: FRED of the Federal Reserve Bank of St. Louis, whose documented API needs a key, and an XML archive (`FRB_h10_xml.zip`) "for users who wish to manually download" the data. No public source without a key is offered for automated reads.

For a bank-specific estimate, TBC documents commercial GEL rates and separate
NBG official-rate endpoints. Requests need a registered developer API key.
This can be a later bank adapter candidate, but a public documentation example
is not permission to bundle a publisher credential. Current rate coverage,
client access rights and production credentials were not tested. A commercial
quote can still differ from the user's executed amount.
[TBC API overview](https://developers.tbcbank.ge/reference/exchangerates-api-overview),
[commercial endpoint](https://developers.tbcbank.ge/reference/exchangerates-get-commercial-rates-api).

## Pair derivation

For a single source, effective date and pivot P, let `q[A]` mean units of A
per one P. Then the multiplier from A to B is `q[B] / q[A]`. Set `q[P] = 1`.

CBR and NBG publish the opposite quote convention. First calculate
`p[A] = publishedValue[A] / nominal[A]`, which is pivot units per one A.
The multiplier from A to B is then `p[A] / p[B]`. Set `p[P] = 1`.

| Pair | NBG derivation, pivot GEL | CBR derivation, pivot RUB |
| --- | --- | --- |
| USD/EUR | `p[USD] / p[EUR]` | `p[USD] / p[EUR]` |
| USD/RUB | `p[USD] / p[RUB]` | `p[USD]` |
| USD/GEL | `p[USD]` | `p[USD] / p[GEL]` |
| EUR/RUB | `p[EUR] / p[RUB]` | `p[EUR]` |
| EUR/GEL | `p[EUR]` | `p[EUR] / p[GEL]` |
| RUB/GEL | `p[RUB]` | `1 / p[GEL]` |

The table means destination units per one source unit. Reverse pairs use the
reciprocal. This is an engineering derivation from each source's quote units.
It does not create a bank buy or sell quote. Prefer one coherent table for all
six pairs. Mixing unrelated source dates or sources can produce inconsistent
cross rates and must be an explicit, retained calculation policy.

## Rights and release limits

Frankfurter's MIT software license does not license its underlying data. The
original provider's terms apply. Its blended rates are its own calculation,
and rates can be late, missing or revised. Therefore a broad default blend
also needs a review of the included datasets. [Frankfurter terms](https://frankfurter.dev/license/).

CBR permits copying with source attribution, but the same site notice contains
a restriction on commercial use. Do not infer permission for a paid app from
public XML access. Obtain clarification for the intended use.
[CBR site notice](https://www.cbr.ru/about/).

ECB requires accurate reproduction and source attribution; modified data must
be identified. Its terms have an additional notice condition for sold documents.
Review that condition for paid distribution and exports.
[ECB disclaimer and copyright](https://www.ecb.europa.eu/services/using-our-site/disclaimer/html/index.en.html).

No blanket commercial FX JSON license was established for NBG in this research.
Terms for its Interactive Statistics service must not automatically be applied
to a different feed. [Interactive Statistics terms](https://nbg.gov.ge/fm/%E1%83%A1%E1%83%A2%E1%83%90%E1%83%A2%E1%83%98%E1%83%A1%E1%83%A2%E1%83%98%E1%83%99%E1%83%90/others/terms-and-conditions-interactive-statistics-en.pdf).
Rights for caching, retained evidence, exports and sync
must be checked for the exact feed before release.

## Fit with existing code

The existing Core types retain a positive decimal rate, currency pair, source,
reference date, optional retrieval instant and manual override.
`ExchangeSelection` handles direct and inverse rates, date cutoffs, a source
restriction, maximum age and manual priority. It does not fetch network data
or traverse a pivot graph. See
[rate models](../Sources/VeyrandiCore/Domain/Numerics/ExchangeRateModels.swift) and
[selection](../Sources/VeyrandiCore/Domain/Calculation/ExchangeSelection.swift).

For a later implementation slice:

- Put HTTP requests and provider DTOs in the integration boundary. Keep Core
  deterministic and independent of a provider's response format.
- Filter catalogs to supported active fiat currencies. A broad source list can
  also contain historical codes, metals, crypto or statistical units.
- Retain rate kind, original provider, feed, nominal units, effective date,
  publication time when defined, retrieval time, raw decimal precision and
  derivation inputs. An accepted basis records the source, rate kind, every leg
  provider and the first leg's publication instant in its provenance; the other
  details stay in the exact derivation.
- Parse decimal tokens without binary floating-point conversion. Derive rates
  with exact rational arithmetic. If a saved decimal is required, define its
  precision and rounding explicitly; a reciprocal can be non-terminating.
- Keep bank amounts and the accepted transaction rate immutable. A market or
  reference refresh can update an estimate but cannot rewrite a payment.
- Fetch rate tables, not private amounts or transaction details. Convert locally.
  The provider still sees a network connection and its public query parameters.
- Cache on the device. Preserve source dates on weekends and holidays. Schedule
  best-effort refresh against source publication rules; do not promise exact
  background execution on iOS.
- Use bounded timeouts, payloads, retries and concurrency. Handle HTTP 429,
  missing currencies, revisions, future effective dates and partial tables.
- A future published table is not yet an effective current rate. A historical
  report must not obtain today's rate silently. State both effective-date and
  information-availability rules for any backtest.
- Source fallback must be visible and retained. It must not switch an explicitly
  selected official series to a blended estimate. Offline use shows the cached
  date, stale state or unavailable state; manual entry remains possible.

These are research recommendations, not new approved production contracts.
They follow [F-008](features/records/f-008-currency-converter.md),
[domain rules](domain-model.md), and
[integration boundaries](architecture/integrations.md).

## Observed checks and remaining acceptance

Three bounded sub-agents researched EU/US official sources, RF/Georgia official
sources and commercial APIs. Only primary provider pages and public read
endpoints were used. No credentials, private finance data or paid accounts were
used. Standard TLS validation remained enabled.

On 2026-10-04, direct HTTPS probes returned usable tables from ECB, CBR, NBG,
Frankfurter and ExchangeRate-API. The latest ECB table was dated 2026-10-02;
CBR and NBG effective tables were dated 2026-10-03. The Frankfurter blend was
dated 2026-10-04 while some contributions were dated 2026-10-02. These dates
show why retrieval time, aggregate date and official effective date must stay
separate. A dated NBG request for 2024-01-01 returned 2023-12-30.

Initial Frankfurter requests with the default Python client received HTTP 403;
an ordinary browser user agent returned HTTP 200. Some Python official-feed
requests failed on local certificate trust; curl succeeded with normal TLS
validation. The ECB SDMX probe timed out. These are limits of the observed
clients, not proof of service-wide failure or a reason to disable TLS checks.

Live evidence is local under `.local-output/fx-research/`. Local probes do not
prove native `URLSession` behavior, access from all target markets, quotas at
release scale, SLA, App Store privacy treatment, or commercial data rights.
Validate those before enabling an adapter. Documentation research changes no
runtime behavior, so TDD and Simulator validation do not apply to this report.
