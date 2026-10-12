# Networking

## Owners

`docs/currency-rate-integrations.md` owns the currency-rate transport. It uses an
ephemeral `URLSession` with normal HTTPS validation, no cookies, no URL cache, no
redirect following, bounded timeouts, and no silent retries. Concurrent reads of
the same source, period, and variant share one request, and cancellation
propagates. Change these rules only through a change to that document. A new
network client needs an `ios-privacy` review before implementation.

## Session cost

- Create one session for each configuration and reuse it. A session for each
  request loses connection reuse and HTTP/2 or HTTP/3 multiplexing.
- A custom session keeps a strong reference to its delegate until you call
  `finishTasksAndInvalidate()` or `invalidateAndCancel()`. A session that is never
  invalidated leaks.
- The async `URLSession` methods cancel the request when the calling task is
  canceled. Do not start a detached request that outlives its screen or service.

## Timeouts and connectivity

- `timeoutIntervalForRequest` limits the idle time between data packets.
  `timeoutIntervalForResource` limits the complete transfer.
- `waitsForConnectivity` (iOS 11) waits for a usable connection instead of failing
  at once. Show the waiting state for a person-initiated refresh; the resource
  timeout still applies.
- `allowsConstrainedNetworkAccess` (Low Data Mode) and
  `allowsExpensiveNetworkAccess` (cellular or a personal hotspot), both iOS 13,
  control background or optional traffic. Rate refreshes that the person did not
  request are candidates for these limits.
- `URLRequest.assumesHTTP3Capable` (iOS 14.5) skips HTTP/3 discovery for a server
  that supports it. It is a request property, not a session setting: set it on
  each request, and only when the provider documents HTTP/3 support.
- Use a background session only for large transfers that must continue while the
  app is suspended. The current features need none.

## Measure

- `urlSession(_:task:didFinishCollecting:)` (iOS 10) delivers
  `URLSessionTaskMetrics`. Each transaction gives timing phases, the
  `networkProtocolName`, and `isReusedConnection`.
- The Instruments Network template shows HTTP traffic and connections for a
  recorded flow.
- Use contract tests with a stub transport for behavior. Live provider timing is
  not a test result; record it as an observation with the date and network.

Request URLs can contain provider credentials. Do not log URLs, headers, or
responses; the integration document allows only the host in descriptions.

## Sources

- Xcode 27.0 SDK: `NSURLSession.h`, `NSURLRequest.h`.
- [URLSession](https://developer.apple.com/documentation/foundation/urlsession)
- [Analyzing HTTP traffic with Instruments](https://developer.apple.com/documentation/foundation/analyzing-http-traffic-with-instruments)
