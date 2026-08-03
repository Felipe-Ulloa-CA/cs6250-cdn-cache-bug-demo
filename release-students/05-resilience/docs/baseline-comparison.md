# Baseline Comparison: CS 6250 Tutorial vs. Project Extension

## Baseline Laboratory

The baseline `release-students/05-resilience` environment provides the
fundamental CDN path:

```text
client -> load balancer -> edge cache -> primary/backup origins
```

It demonstrates local Docker Compose deployment, NGINX proxying, caching, and
resilience behavior.

## Extensions Added for This Demo

### 1. Personalized origin responses

`lua/origin.lua` reads the `user` query parameter and places it in the JSON
response. This makes cache correctness observable.

### 2. Deliberately vulnerable cache key

`nginx.edge.vulnerable.conf` uses `$uri`, so the following requests map to one
cache key:

```text
/videos/news.mp4?user=alice
/videos/news.mp4?user=bob
```

### 3. Corrected cache key

`nginx.edge.fixed.conf` uses `$request_uri`, so each user query maps to a
separate entry.

### 4. Telemetry headers

The edge exposes:

- `X-Cache-Status`
- `X-Cache-Key`
- `X-CDN-Node`
- `X-Upstream-Addr`
- `X-Upstream-Status`

### 5. Automated assertion harness

`scripts/demo.sh` automatically validates:

- HTTP status `200`
- expected `MISS` or `HIT`
- expected user in the JSON body
- expected cache-key fragment
- absence of `?user=` in the vulnerable key
- presence of the user query in the corrected key

## Preserved Resilience Behavior

The NGINX upstream keeps `origin-a` as the primary server and `origin-b` as a
backup. The demo does not remove the multi-origin topology, although its
recorded scenario focuses on cache correctness rather than failover.
