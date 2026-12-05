---
layout: post
title:  "more-log4j2-2.2.0 has been released"
categories: "Java log4j2 Logging"
excerpt: "Reworked throttling and a hardened AsyncHttpAppender released as part of more-log4j2-2.2.0"
---

I have spent quite some time hardening more-log4j2 after doing an extensive review of the entire code-base
with Claude Fable 5.2 and Opus 5.5. Here is what changes with [more-log4j2-2.2.0](https://github.com/mlangc/more-log4j2#more-log4j2):

* [ThrottlingFilter](https://github.com/mlangc/more-log4j2#Throttling-Filter) has been reworked completely:
  * The old implementation contained a deliberately accepted race to max out performance, which would occasionally let
    additional logs through. The new implementation is 100% exact and still significantly more lightweight than the
    [BurstFilter](https://logging.apache.org/log4j/2.x/manual/filters.html#BurstFilter) shipped with log4j2:
    `ThrottlingFilter` encodes its state in a single atomic long and doesn't allocate any objects.
* Fixes in the [AsyncHttpAppender](https://github.com/mlangc/more-log4j2#Async-HttpAppender):
  * There is no longer a tiny chance of events being stuck in the internal buffer of the appender under very special
    conditions.
  * `readTimeoutMs` now consistently applies to the whole request on all supported Java versions, instead of only the
    time it takes to receive the response headers. This issue has been addressed in `java.net.http.HttpClient`
    in the scope of [JDK-8208693](https://bugs.openjdk.org/browse/JDK-8208693) with Java 26. The appender adds its own
    deadline for older Java versions.
  * Invalid header values are no longer written to the status log, since they might contain sensitive information.
  * APIs reachable from `AsyncHttpAppender.BatchCompletionEvent` that were previously package private are now public.
  * Response bodies are consumed only up to a limit to avoid issues if logs are pushed to misbehaved servers.

Apart from that, I've worked quite a bit on chasing flaky tests and refactored the code here and there to make it
more readable.