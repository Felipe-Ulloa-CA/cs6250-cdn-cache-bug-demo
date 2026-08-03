# Three-Minute Walkthrough Script

## 0:00–0:30 — Introduction

> Hello, my name is Felipe Ulloa. For the CS 6250 extra-credit project, I
> extended the BuzzStream CDN resilience lab to demonstrate a personalized
> content cache-key bug and its correction.

Show the repository README and architecture diagram.

## 0:30–1:00 — Explain the bug

Open:

- `nginx/nginx.edge.vulnerable.conf`
- `nginx/nginx.edge.fixed.conf`

Say:

> The vulnerable configuration uses `$uri`, which excludes query parameters.
> Therefore, requests for Alice and Bob can map to the same cache entry. The
> corrected configuration uses `$request_uri`, which includes the query
> string.

## 1:00–2:20 — Run the demo

From `release-students/05-resilience` run:

```bash
./scripts/demo.sh
```

Point out:

1. NGINX configuration validation succeeds.
2. Alice's first request is a `MISS`.
3. Bob's request is a `HIT` but returns `user=alice`.
4. After the fix, Alice and Bob receive separate `MISS` responses.
5. Bob's repeated request becomes a correct `HIT` for `user=bob`.
6. `X-Cache-Key` visibly changes from a key without the query string to keys
   containing `?user=alice` and `?user=bob`.

## 2:20–2:50 — Engineering trade-off

> `$request_uri` restores isolation, but including every query parameter can
> fragment the cache and reduce the hit ratio. A production design should
> include only response-relevant parameters or bypass caching for sensitive
> personalized content.

## 2:50–3:00 — Close

> The automated assertions confirm that the vulnerable and corrected states
> behave exactly as expected. The repository contains complete setup and
> reproduction instructions.
