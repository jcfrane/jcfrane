#!/usr/bin/env bash
set -euo pipefail

: "${CLOUDFLARE_ACCOUNT_ID:?}" "${CLOUDFLARE_API_TOKEN:?}" "${TURNSTILE_SECRET:?}" "${GITHUB_SHA:?}"
wrangler=./node_modules/.bin/wrangler
umask 077
secrets=$(mktemp "${RUNNER_TEMP:?}/worker.XXXXXX")
trap 'rm -f "$secrets"' EXIT

# The Worker already exists. A failed lookup must never rotate the Rails key.
existing=$("$wrangler" secret list --format json)
jq -e 'type == "array"' <<< "$existing" >/dev/null
if jq -e 'any(.[]; .name == "SECRET_KEY_BASE")' <<< "$existing" >/dev/null; then
  jq -n '{TURNSTILE_SECRET: env.TURNSTILE_SECRET}' > "$secrets"
else
  openssl rand -hex 64 | jq -R '{SECRET_KEY_BASE: ., TURNSTILE_SECRET: env.TURNSTILE_SECRET}' > "$secrets"
fi
unset TURNSTILE_SECRET

"$wrangler" d1 migrations apply DB --remote
"$wrangler" deploy --tag "${GITHUB_SHA:0:12}" --secrets-file "$secrets"
