# Data feed rights research

Date of research: 2026-11-11. Status: input for the owner. This file decides
nothing. The owner decides each feed after reading it.

This file is not legal advice. It records what each provider publishes. A lawyer
must confirm each feed that the owner chooses before release.

## Scope

Veyrandi is a paid iOS app. The app fetches a feed on the device, shows the
data, and keeps it on the device. There is no Veyrandi server. The person turns
each feed on (see `docs/product-decisions.md`, "Exchange-rate feeds" and "Feed
rights check").

Six feeds:

- Exchange rates: National Bank of Georgia (NBG), European Central Bank (ECB),
  Bank of Russia (CBR).
- Statistics: Geostat (Georgia), Eurostat (EU), Rosstat (Russia). On 2026-12-21
  the owner replaced Rosstat with the World Bank Poverty and Inequality Platform;
  its terms are in [data sources](../insights/data-sources.md#rights-and-attribution)
  and still need the owner's release decision.

Method:

- Primary sources only: the provider's own pages. The page text was read on
  2026-11-11.
- Quotes are short. A quote marked "translated" is our translation from Russian.
- Confidence: High means the provider states the rule in clear words. Medium
  means the rule exists but has a gap or a conflict. Low means we could not read
  the primary text.

## Summary

| Feed | Confidence | Main result |
| --- | --- | --- |
| NBG rates | Low | The data is public and has a JSON link. No terms of use were found. |
| ECB rates | High | Free use with conditions. Cite the ECB. Use is "for information only". |
| CBR rates | Medium | Copying is allowed with a source link. One sentence about commercial use conflicts with it. |
| Geostat | High | Any use, also commercial, with Geostat named as the source. |
| Eurostat | High | Commercial use allowed with the source named. CC BY 4.0 for content. Some data excluded. |
| Rosstat | Low | The site was not readable here. A search result says open data is free to use with a source link. |

## 1. National Bank of Georgia (NBG)

Confidence: Low (no terms found).

Sources:

- Official rate page, with JSON and RSS links:
  <https://nbg.gov.ge/en/monetary-policy/currency>
- JSON link used by that page:
  `http://nbg.gov.ge/gw/api/ct/monetarypolicy/currencies/en/json/?date=YYYY-MM-DD`
  (the HTTPS form answered with data on 2026-11-11; the page itself links the
  HTTP form).
- User policy page: <https://nbg.gov.ge/en/user-policy>
- Terms link in the page footer: <https://nbg.gov.ge/en/cookie-policy>
- Rules for the official rate:
  <https://nbg.gov.ge/en/page/legal-acts> (PDF "Rules concerning the
  determination of the official exchange rate", linked from the rate page).

Findings:

- The official rate page links to the JSON and RSS feeds. NBG publishes the
  feeds on purpose for use by others.
- The user policy page covers personal data and cookies only. The footer
  "Terms and conditions" link opens the cookie policy. We found no text about
  copyright, reuse, attribution, commercial use, redistribution or rate limits.
- The rate page says: "The official exchange rate is an indicative rate and its
  use is not obligatory except for instances set by the relevant legal
  requirements."
- A different page (commercial bank rates) says its data comes from commercial
  banks and can change at any time. That page is not the official-rate feed.
- The feed needs no key.

Allowed use:

| Question | Answer |
| --- | --- |
| Fetch in an app | Not stated. The feed is public and linked from the page. |
| Show | Not stated. |
| Keep on the device | Not stated. |
| Attribution text | None required in the text we found. |
| Rate limit | None published. |
| Commercial use | Not stated. |
| Redistribution | Not stated. |

Open questions:

1. Does NBG accept reuse of the official rate in a paid app? No written rule
   exists on the pages we read. Ask NBG by e-mail and keep the answer.
2. Does NBG intend the `/gw/api/` path for third-party use? It is not
   documented as a public API.
3. Is there a Georgian-language terms page with more text? We read the English
   pages only.

## 2. European Central Bank (ECB)

Confidence: High.

Sources:

- Disclaimer and copyright:
  <https://www.ecb.europa.eu/home/disclaimer/html/index.en.html>
- Reference rates page:
  <https://www.ecb.europa.eu/stats/policy_and_exchange_rates/euro_reference_exchange_rates/html/index.en.html>
- Daily file (HTTP 200 on 2026-11-11):
  `https://www.ecb.europa.eu/stats/eurofxref/eurofxref-daily.xml`
- ECB Data Portal API help: <https://data.ecb.europa.eu/help/api/data>

Findings:

- Copyright is held by the ECB for the whole site. Free use of the information
  is allowed under these conditions (from the disclaimer page):
  - The information must appear accurately, and the ECB must be cited as the
    source.
  - If the information is in a document that is sold, the publisher must tell
    buyers, before they pay and each time they access it, that the information
    is free on the ECB site.
  - If the user modifies the data (the page gives seasonal adjustment and growth
    rates as examples), this must be stated explicitly.
- The rate page says: the reference rates "are published for information
  purposes only. Using the rates for transaction purposes is strongly
  discouraged."
- Update time: about 16:00 CET each working day, except TARGET closing days.
- The ECB accepts no liability for the material on the site.
- The ECB Data Portal API help pages that we read have no separate terms or rate
  limit.

Allowed use:

| Question | Answer |
| --- | --- |
| Fetch in an app | Yes. Free use, no key. |
| Show | Yes, with the ECB cited as the source. |
| Keep on the device | Yes. Storage is not restricted. |
| Attribution text | No fixed text. The ECB must be cited as the source. The ECB is already planned in the decision of 2026-11-09. |
| Rate limit | None published. |
| Commercial use | Not forbidden. The "sold documents" condition applies to a paid product. |
| Redistribution | Allowed with the same conditions. |

Open questions:

1. Is a paid app a "document that is sold"? If yes, the app must tell buyers
   before payment that the ECB data is free on the ECB site. The App Store page
   and the app can carry that sentence. Lawyer to confirm.
2. If Veyrandi converts or rounds a rate, is that a "modification"? If yes, the
   app must say it changed the data.
3. The "information only; not for transactions" note: does a money app that
   converts amounts need a disclaimer next to the rate?
4. We did not read the PDF "Framework for the euro foreign exchange reference
   rates". Read it before release.

## 3. Bank of Russia (CBR)

Confidence: Medium (clear permission, one conflicting sentence).

Sources (Russian pages; translated quotes):

- About the site, use of information: <https://cbr.ru/about/>
  (page last updated 2 December 2019 according to the page)
- User agreement (public offer): <https://cbr.ru/user_agreement/>
  (last updated 10 March 2026 according to the page)
- Daily rate file (HTTP 200 on 2026-11-11):
  `https://www.cbr.ru/scripts/XML_daily.asp`
- XML service description: <https://www.cbr.ru/development/SXML/>

Findings:

- Copying of information from cbr.ru is allowed if a link to the source is
  given. For online media the link must be a hyperlink to the exact page.
- The "About the site" page also says: all materials of the site may be
  reproduced in any media, on Internet servers or on any other carrier, without
  limit on volume or time. The only condition is a link to the primary source.
- The same page says: the information resources are owned by the Central Bank of
  the Russian Federation. It also says: this information "cannot be considered
  an object for use for commercial purposes" (translated). This sentence
  conflicts with the permission above. The page does not explain the conflict.
- The user agreement is a public offer. It says: when you quote site materials a
  link to the site is mandatory. It also forbids actions that can disturb the
  normal work of the site services. The bank can change the agreement at any
  time without notice. Use of the site means acceptance.
- Official rates are set every day by order of the Bank of Russia, without an
  obligation to buy or sell at this rate (FAQ page on cbr.ru).
- The XML page is a technical-resource page. We found no rate limit on it.

Allowed use:

| Question | Answer |
| --- | --- |
| Fetch in an app | Probably yes. The XML service is published for programs. No key. |
| Show | Yes, with a source link. |
| Keep on the device | Yes. The page allows reproduction on "any other carrier" without time limit. |
| Attribution text | A link to the source is required. No fixed wording. |
| Rate limit | None published. The user agreement forbids disturbing the services. |
| Commercial use | Unclear. The page contains both a broad permission and a "not for commercial purposes" sentence. |
| Redistribution | Allowed with a source link. |

Open questions:

1. Which sentence rules for a paid app: "reproduce without limits" or "not an
   object for commercial use"? Ask the CBR press service (the page names it as
   the contact for questions on use).
2. Is the XML service covered by the "About the site" text? It is a service, not
   a published document.
3. Sanctions and App Store rules for a feed from a Russian state body are a
   separate question. This research does not cover them.

## 4. Geostat (National Statistics Office of Georgia)

Confidence: High.

Source: <https://geostat.ge/en/page/monacemta-gamoyenebis-pirobebi> ("Terms of
Use").

Findings:

- Geostat gives users the right to "download, use, adapt, modify, create
  derivative works of, disseminate, copy, and share" statistical data, metadata
  and official publications, "for any purpose, including commercial and
  non-commercial use, without restriction", and without prior permission.
- The permission does not cover third-party copyright material, for example
  photos and illustrations.
- The permission does not cover logos and trademarks, unless they are part of a
  Geostat publication that is distributed unchanged.
- Users "should indicate Geostat as a source of information".
- Geostat accepts no responsibility for loss from use of its data, or for data
  that the user processed wrongly or misread.
- We did not find a rate limit, an API terms page or a fixed attribution text.

Allowed use:

| Question | Answer |
| --- | --- |
| Fetch in an app | Yes, with no prior permission. The terms do not name a feed or API. |
| Show | Yes, with Geostat named as the source. |
| Keep on the device | Yes. |
| Attribution text | "Geostat" named as the source. No fixed wording. |
| Rate limit | None published. |
| Commercial use | Yes, stated in clear words. |
| Redistribution | Yes. |

Open questions:

1. Which Geostat data has a machine-readable endpoint? The release needs a stable,
   documented URL. Not yet checked.
2. Does the logo rule block the use of the Geostat name as a text credit? The
   text credit is not a logo, so the risk is low.

## 5. Eurostat

Confidence: High.

Sources:

- Copyright notice and free re-use:
  <https://ec.europa.eu/eurostat/help/copyright-notice>
- Commission reuse decision (12 December 2011, Decision 2011/833/EU), linked
  from that notice.
- API introduction:
  <https://ec.europa.eu/eurostat/web/user-guides/data-browser/api-data-access/api-introduction>
- Fair use of the API:
  <https://ec.europa.eu/eurostat/web/user-guides/data-browser/api-data-access/api-detailed-guidelines/asynchronous-api>

Findings:

- Eurostat content is licensed under Creative Commons Attribution 4.0
  International. You can re-use it if you acknowledge the source and indicate
  any changes.
- The notice says: reuse of statistical data, metadata and publications "for
  commercial or non-commercial purposes is authorised provided the source is
  acknowledged".
- When the reuse changes data or text, this must be stated clearly to the end
  user. A disclaimer that Eurostat is not responsible must be included.
- Logos and trademarks are excluded, except inside an unchanged Eurostat
  publication.
- These items are for non-commercial reuse only:
  - data marked as coming from sources other than Eurostat;
  - publications with copyright held partly or fully by other organisations;
  - data for countries other than EU members, EFTA members and official
    acceding or candidate countries (examples on the page: the United States,
    Japan, China). The notice lists the exception; read the full list before
    release.
- The notice says individual documents can carry their own conditions.
- The API is "free of charge programmatic access". Datasets update twice a day
  (11:00 and 23:00 CET).
- Fair use: the API forces a request into asynchronous processing when the
  number of concurrent requests, the number of requests per day, 7 days or 30
  days, or the cumulative "extraction cost" passes a threshold. A request over
  5,000,000 cells gets error 413. The thresholds are not published as numbers
  on the page we read.

Allowed use:

| Question | Answer |
| --- | --- |
| Fetch in an app | Yes. Free API, no key. |
| Show | Yes, with Eurostat acknowledged. |
| Keep on the device | Yes. |
| Attribution text | Source acknowledged; for changes, say so and add the non-responsibility disclaimer. No fixed credit line for plain reuse. |
| Rate limit | Fair-use rules with unpublished thresholds. Small filtered requests stay far below the 5,000,000-cell limit. |
| Commercial use | Yes for Eurostat data, with the exceptions above. |
| Redistribution | Yes, with the same conditions. |

Open questions:

1. Which indicators will the app fetch? Each must be Eurostat's own data for an
   EU, EFTA or candidate country. Check the list per indicator.
2. If the app computes a figure from Eurostat data (for example a change rate),
   the app must say it changed the data and show the disclaimer.
3. The app reads only small, filtered series. Fair-use thresholds are
   therefore unlikely to matter. A published number would confirm this.

## 6. Rosstat

Confidence: Low. We could not read the primary pages.

Sources:

- Open data section: <https://rosstat.gov.ru/opendata>
- Open data tools page: <https://rosstat.gov.ru/folder/12796>
- Privacy policy: <https://rosstat.gov.ru/politika-konfidencialnosti>
- "Standard conditions of use of public information published on the Internet
  as open data" (PDF and DOCX on the site). We did not open it.

What happened:

- `rosstat.gov.ru` did not open from this computer. `curl` timed out. The browser
  stopped with `ERR_CERT_AUTHORITY_INVALID`: the site uses a certificate from a
  CA that this computer does not trust. We did not turn off certificate checks.
- A web search limited to `rosstat.gov.ru` returned a summary of Rosstat's own
  open-data pages. We could not check that summary against the page text. Treat
  it as a lead, not as a finding.
- The summary says: the user can use open data without a contract, free of
  charge, with no territory limit, also for commercial aims, also to build
  programs and applications. The user must keep the link to the source, must
  not distort the data, and must use it for lawful aims only. Rosstat takes no
  responsibility for the result.

This also raises a technical point for the app: a device without the Russian
trusted root CA may not connect to Rosstat over HTTPS. The app should not ship
a workaround that turns off certificate checks.

Allowed use (unverified):

| Question | Answer |
| --- | --- |
| Fetch in an app | Unverified. Open data is said to allow programs and applications. The TLS trust problem may block the fetch on iOS. |
| Show | Unverified. A source link is said to be required. |
| Keep on the device | Unverified. |
| Attribution text | Unverified. A link to the source. |
| Rate limit | Unknown. |
| Commercial use | Unverified. Said to be allowed for open data. |
| Redistribution | Unverified. |

Open questions:

1. What do the "Standard conditions" say? Read the PDF from a computer that
   trusts the Russian CA, or ask Rosstat.
2. Does the app fetch an open-data set (with a licence) or a page from the
   statistics showcase (no licence found)? The rules can differ.
3. Does iOS accept the Rosstat certificate chain? Test on a device before any
   decision. Do not add a bypass.
4. Sanctions and App Store rules for a feed from a Russian state body are a
   separate question. This research does not cover them.

## Cross-feed notes

- No feed in this list needs an API key or a sign-up.
- No feed publishes a numeric request limit for small requests. Fetch once a day
  at most. The ECB updates at about 16:00 CET on working days; Eurostat updates
  at 11:00 and 23:00 CET; NBG's rate for a day is set the evening before.
- The strongest terms are Eurostat, Geostat and ECB. The weakest are NBG (no
  terms) and Rosstat (not readable).
- The app text can carry one credit line per active feed. The owner decides the
  wording; no provider sets the exact wording.

## Table for the owner

| Feed | Allowed use | Conditions | Open question |
| --- | --- | --- | --- |
| NBG rates | Unknown: no terms published | None found | Written answer from NBG on reuse in a paid app |
| ECB rates | Yes, free, also in a paid app | Cite the ECB. Say when data is modified. Tell buyers before payment that the data is free on the ECB site. | Is a paid app a "sold document"? Disclaimer for conversions? |
| CBR rates | Probably yes | Link to the source | "Reproduce without limits" or "not for commercial use"? Ask the CBR press service |
| Geostat | Yes, also commercial | Name Geostat as the source | Which documented endpoint will the app fetch? |
| Eurostat | Yes, also commercial | Acknowledge the source. State changes and add the disclaimer. EU, EFTA and candidate-country data only for commercial use. | Is each chosen indicator Eurostat's own data for an allowed country? |
| Rosstat | Unverified; open data said to be free | Link to the source (unverified) | Read the "Standard conditions". Does iOS trust the site certificate? |
