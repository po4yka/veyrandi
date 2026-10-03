# J-090 — Check Apple local analysis readiness

Status: Planned.

## Goal and linked features

Start a local explanation only when Apple on-device generation is ready. Use F-180, F-160, F-076, F-083, and F-051.

## Preconditions

The user has a financial report and has selected local analysis. The application supports the installed operating system. No external processing consent is assumed.

## Main path

1. The user selects a period and asks for an explanation of the report.
2. The application checks the operating system API, device eligibility, region, and runtime model availability.
3. It checks the requested input and response languages. A supported interface language is insufficient evidence of model support.
4. The application shows the selected period, context, and local processing mode.
5. If checks pass, the user starts a bounded local request. The result retains the report and identifies its source scope.
6. If settings or model state change before generation, the application repeats the readiness check.

## Result

The user receives a local explanation or an actionable unavailable state. Ordinary reports, entry, and edits remain available.

## Recovery and alternatives

For a pending download or disabled Apple Intelligence, show the relevant system requirement and allow a later retry. For an unsupported language, let the user explicitly select a supported response language or keep the original report. Do not translate private inputs or enable cloud processing automatically.

## Decisions

Use runtime language support and availability as the final check. A device allowlist and operating system version alone cannot establish readiness.
