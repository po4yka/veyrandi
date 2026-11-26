# 0031. Decisions in Network

Status: Accepted

## Context

These decisions were code comments. ADR 0001 removed the comments and moved
the decisions here. Each entry names the file that holds the code.

## Decisions

### VeyrandiIntegrations: Network

- Offline means that nothing was sent. A connection lost on the way may have delivered the request. (`Sources/VeyrandiIntegrations/Network/SecureHTTP.swift`)

### VeyrandiIntegrations: Network concurrency

- SecureBodyCollector cancels the task when the declared or received size passes the limit. It refuses redirects. The outcome can arrive before or after start, and cancel can run on any thread, so a lock guards a state machine: the first outcome wins and start delivers an earlier outcome. (`Sources/VeyrandiIntegrations/Network/SecureHTTP.swift`)

### VeyrandiIntegrations: Network privacy

- The URL, headers and body can hold a key or private text. Every textual and reflected form of SecureHTTPRequest shows only the method and the host. (`Sources/VeyrandiIntegrations/Network/SecureHTTP.swift`)
