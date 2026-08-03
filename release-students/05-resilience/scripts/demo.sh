#!/usr/bin/env bash
set -Eeuo pipefail

LAB_URL="${LAB_URL:-http://localhost:18080}"

cleanup_on_error() {
    local exit_code=$?
    if [[ $exit_code -ne 0 ]]; then
        printf '\n[!] Demo failed. Recent container logs:\n' >&2
        docker compose logs --tail=80 >&2 || true
    fi
    exit "$exit_code"
}
trap cleanup_on_error EXIT

flush_cache() {
    docker compose exec -T edge sh -c 'rm -rf /var/cache/nginx/*' || true
    printf '[+] Verifying NGINX configuration syntax:\n'
    docker compose exec -T edge nginx -t
    docker compose exec -T edge nginx -s reload >/dev/null 2>&1
    sleep 2
}

wait_until_ready() {
    printf '[+] Waiting for the CDN stack to become ready...\n'
    local attempt
    for attempt in {1..30}; do
        if curl -fsS --max-time 3 "${LAB_URL}/health?user=ready" >/dev/null 2>&1; then
            printf '[+] CDN stack is ready.\n'
            return 0
        fi
        sleep 1
    done

    printf '[!] CDN stack did not become ready within 30 seconds.\n' >&2
    return 1
}

extract_header() {
    local response="$1"
    local header_name="$2"

    printf '%s\n' "$response" |
        awk -v target="$header_name" '
            BEGIN { IGNORECASE = 1 }
            {
                line = $0
                sub(/\r$/, "", line)
                split(line, parts, ":")
                if (tolower(parts[1]) == tolower(target)) {
                    sub(/^[^:]*:[[:space:]]*/, "", line)
                    print line
                    exit
                }
            }
        '
}

assert_request() {
    local label="$1"
    local url="$2"
    local expected_cache="$3"
    local expected_user="$4"
    local expected_key_fragment="$5"
    local forbidden_key_fragment="${6:-}"

    printf '\n[>] %s\n' "$label"

    local response
    response="$(curl -sS -i --max-time 10 "$url")"

    local http_status
    http_status="$(printf '%s\n' "$response" | awk 'NR == 1 { print $2 }')"

    local cache_status
    cache_status="$(extract_header "$response" "X-Cache-Status")"

    local cache_key
    cache_key="$(extract_header "$response" "X-Cache-Key")"

    local upstream_addr
    upstream_addr="$(extract_header "$response" "X-Upstream-Addr")"

    local body
    body="$(printf '%s\n' "$response" | awk 'BEGIN { body = 0 } /^\r?$/ { body = 1; next } body { print }' | tail -n 1)"

    printf '    HTTP Status:          %s\n' "${http_status:-UNKNOWN}"
    printf '    X-Cache-Status:       %s\n' "${cache_status:-UNKNOWN}"
    printf '    X-Cache-Key:          %s\n' "${cache_key:-UNKNOWN}"
    printf '    X-Upstream-Addr:      %s\n' "${upstream_addr:-CACHE_HIT_OR_UNKNOWN}"
    printf '    Body:                 %s\n' "${body:-EMPTY}"

    if [[ "$http_status" != "200" ]]; then
        printf '    [ASSERTION FAILED] Expected HTTP 200, got %s\n' "$http_status" >&2
        return 1
    fi

    if [[ "$cache_status" != "$expected_cache" ]]; then
        printf '    [ASSERTION FAILED] Expected cache status %s, got %s\n' \
            "$expected_cache" "${cache_status:-UNKNOWN}" >&2
        return 1
    fi

    if [[ "$body" != *"\"user\":\"${expected_user}\""* ]]; then
        printf '    [ASSERTION FAILED] Expected user=%s in body.\n' \
            "$expected_user" >&2
        return 1
    fi

    if [[ "$cache_key" != *"$expected_key_fragment"* ]]; then
        printf '    [ASSERTION FAILED] Cache key is missing %s\n' \
            "$expected_key_fragment" >&2
        return 1
    fi

    if [[ -n "$forbidden_key_fragment" &&
          "$cache_key" == *"$forbidden_key_fragment"* ]]; then
        printf '    [ASSERTION FAILED] Cache key unexpectedly contains %s\n' \
            "$forbidden_key_fragment" >&2
        return 1
    fi

    printf '    [PASS] %s; user=%s; key verified.\n' \
        "$expected_cache" "$expected_user"
}

printf '%s\n' \
    '==================================================================' \
    ' CS 6250 Extra Credit: CDN Cache Correctness & Personalization Bug' \
    '=================================================================='

printf '\n[+] Activating vulnerable baseline configuration...\n'
cp nginx/nginx.edge.vulnerable.conf nginx/nginx.edge.conf
docker compose up -d
wait_until_ready
flush_cache

printf '\n%s\n' \
    '------------------------------------------------------------------' \
    ' PHASE 1: DEMONSTRATING THE VULNERABILITY (Key: $uri)' \
    '------------------------------------------------------------------'

assert_request \
    'Req 1 (Alice): /videos/news.mp4?user=alice' \
    "${LAB_URL}/videos/news.mp4?user=alice" \
    'MISS' \
    'alice' \
    '/videos/news.mp4' \
    '?user='

assert_request \
    'Req 2 (Bob - vulnerable): /videos/news.mp4?user=bob' \
    "${LAB_URL}/videos/news.mp4?user=bob" \
    'HIT' \
    'alice' \
    '/videos/news.mp4' \
    '?user='

printf '\n%s\n' \
    '------------------------------------------------------------------' \
    ' PHASE 2: APPLYING THE FIX (Key: $request_uri)' \
    '------------------------------------------------------------------'

printf '\n[+] Activating corrected edge configuration...\n'
cp nginx/nginx.edge.fixed.conf nginx/nginx.edge.conf
flush_cache

assert_request \
    'Req 3 (Alice - fixed): /videos/news.mp4?user=alice' \
    "${LAB_URL}/videos/news.mp4?user=alice" \
    'MISS' \
    'alice' \
    '/videos/news.mp4?user=alice'

assert_request \
    'Req 4 (Bob - fixed first request): /videos/news.mp4?user=bob' \
    "${LAB_URL}/videos/news.mp4?user=bob" \
    'MISS' \
    'bob' \
    '/videos/news.mp4?user=bob'

assert_request \
    'Req 5 (Bob - fixed repeated request): /videos/news.mp4?user=bob' \
    "${LAB_URL}/videos/news.mp4?user=bob" \
    'HIT' \
    'bob' \
    '/videos/news.mp4?user=bob'

printf '\n[+] Restoring vulnerable configuration for a repeatable next run...\n'
cp nginx/nginx.edge.vulnerable.conf nginx/nginx.edge.conf
flush_cache >/dev/null 2>&1 || true

trap - EXIT

printf '\n%s\n' \
    '==================================================================' \
    ' DEMO COMPLETE: All assertions passed successfully!' \
    '=================================================================='
