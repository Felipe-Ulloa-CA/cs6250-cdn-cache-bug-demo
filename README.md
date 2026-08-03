# CDN Cache Correctness & Personalization Vulnerability Demo

## Overview & Motivation

This project extends the baseline CS 6250 BuzzStream CDN tutorial release
(`release-students/05-resilience`) to demonstrate and correct a
personalized-content cache isolation bug.

In a Content Delivery Network, edge response caching is governed by a
`proxy_cache_key`. When personalized content is cached using only the base
`$uri`, the cache ignores query strings such as `?user=alice` and
`?user=bob`. Two logically different responses can therefore map to the same
cache entry.

The demo first proves the vulnerable behavior: Bob receives Alice's cached
response. It then changes the key to `$request_uri`, clears the edge cache,
reloads NGINX, and proves that Alice and Bob receive isolated cache entries.

## What Changed from the Baseline Tutorial

- **Personalized Lua origin:** `lua/origin.lua` reads `?user=...` and includes
  the user in the JSON response.
- **Vulnerable cache configuration:** `nginx/nginx.edge.vulnerable.conf`
  intentionally uses `$uri`, excluding the query string.
- **Corrected cache configuration:** `nginx/nginx.edge.fixed.conf` uses
  `$request_uri`, including the query string.
- **Visible evidence:** The edge returns `X-Cache-Status`, `X-Cache-Key`,
  `X-CDN-Node`, `X-Upstream-Addr`, and `X-Upstream-Status`.
- **Automated verification:** `scripts/demo.sh` checks HTTP status, cache
  status, cache-key contents, and the user in the JSON body.
- **Multi-origin resilience retained:** `origin-a` is primary and `origin-b`
  is configured as its backup.

See
`release-students/05-resilience/docs/baseline-comparison.md`
for a focused baseline comparison.

## Architecture

```text
Client (curl)
      |
      v
Load Balancer :18080
      |
      v
CDN Edge :18081  ---- [NGINX cache]
      |
      +----> origin-a :18082  (primary)
      |
      +----> origin-b :18083  (backup)

Vulnerable cache key: $uri
Corrected cache key:  $request_uri
```

## Trade-off: Cache Isolation vs. Hit Ratio

Using `$request_uri` prevents requests with different query strings from
sharing the same cache entry. However, including every query parameter may
fragment the cache and reduce the hit ratio when URLs contain irrelevant or
highly variable parameters, such as tracking IDs.

In production, a stronger design is to include only the parameters that
materially affect the response, or to bypass caching entirely for sensitive
personalized endpoints.

## Repository Layout

```text
cs6250-cdn-cache-bug-demo/
├── README.md
├── CANVAS_SUBMISSION.txt
├── ED_POST.txt
├── SUBMISSION_CHECKLIST.md
├── VIDEO_SCRIPT.md
└── release-students/
    └── 05-resilience/
        ├── docker-compose.yml
        ├── docs/
        │   └── baseline-comparison.md
        ├── lua/
        │   └── origin.lua
        ├── nginx/
        │   ├── nginx.origin.conf
        │   ├── nginx.edge.conf
        │   ├── nginx.edge.vulnerable.conf
        │   ├── nginx.edge.fixed.conf
        │   └── nginx.loadbalancer.conf
        └── scripts/
            └── demo.sh
```


## Run Without Installing Docker

Local Docker installation is not required. The repository includes a GitHub
Codespaces configuration that provides Docker and Docker Compose in a
browser-based cloud environment.

See [`RUN_WITHOUT_LOCAL_DOCKER.md`](RUN_WITHOUT_LOCAL_DOCKER.md) for the exact
browser-only instructions.


## Reproducibility Steps

### Prerequisites

- Docker with Docker Compose
- Bash
- `curl`

### 1. Clone the repository

```bash
git clone https://github.com/<your-username>/cs6250-cdn-cache-bug-demo.git
cd cs6250-cdn-cache-bug-demo/release-students/05-resilience
```

### 2. Run the automated demo

```bash
chmod +x scripts/demo.sh
./scripts/demo.sh
```

The script:

1. Activates the vulnerable `$uri` configuration.
2. Starts the Docker Compose stack.
3. Waits for the CDN to become ready.
4. Clears the cache and validates NGINX configuration.
5. Proves that Bob receives Alice's cached response.
6. Activates the corrected `$request_uri` configuration.
7. Clears the cache and reloads NGINX.
8. Proves that Alice and Bob receive isolated entries.
9. Restores the vulnerable configuration for repeatable future runs.

### 3. Expected result

```text
PHASE 1
Alice: MISS, user=alice, cache key excludes ?user=
Bob:   HIT,  user=alice, cache key excludes ?user=

PHASE 2
Alice: MISS, user=alice, cache key includes ?user=alice
Bob:   MISS, user=bob,   cache key includes ?user=bob
Bob:   HIT,  user=bob,   cache key includes ?user=bob

DEMO COMPLETE: All assertions passed successfully!
```

### 4. Clean up

```bash
docker compose down -v
```

## Observed Evidence

### Vulnerable behavior

Configuration:

```nginx
proxy_cache_key "$scheme$request_method$host$uri";
```

Expected sequence:

```text
Alice request: MISS, body contains user=alice
Bob request:   HIT,  body still contains user=alice
```

The two requests have different query parameters but use the same cache key.

### Corrected behavior

Configuration:

```nginx
proxy_cache_key "$scheme$request_method$host$request_uri";
```

Expected sequence:

```text
Alice request: MISS, body contains user=alice
Bob request:   MISS, body contains user=bob
Bob repeated:  HIT,  body contains user=bob
```

## Limitations and Future Work

- `$request_uri` includes every query parameter, including parameters that may
  not affect content.
- Real personalized or confidential responses often should not be cached at
  all.
- A future extension could selectively normalize the cache key or bypass cache
  when an authentication cookie or authorization header is present.
- The backup origin is retained, but the video focuses on cache correctness,
  not failover behavior.

## Public Submission Requirements

Before submitting, verify that:

- The GitHub repository is public.
- The walkthrough video is public.
- The Ed Discussion reply contains the repository and video links.
- Canvas contains the GitHub, video, and Ed links.
- The README commands work from a fresh clone.
