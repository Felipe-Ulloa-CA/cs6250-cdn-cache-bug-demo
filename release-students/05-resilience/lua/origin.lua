local args = ngx.req.get_uri_args()
local user = args["user"] or "guest"
local timestamp = os.date("!%Y-%m-%dT%H:%M:%SZ")
local origin = os.getenv("HOSTNAME") or "unknown-origin"

ngx.header.content_type = "application/json"
ngx.say(string.format(
    '{"status":"ok","user":"%s","timestamp":"%s","resource":"%s","origin":"%s"}',
    user,
    timestamp,
    ngx.var.uri,
    origin
))
