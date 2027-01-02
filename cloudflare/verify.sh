#!/usr/bin/env bash
set -euo pipefail
site=https://jcfrane.cj5g44dwv8.workers.dev
release=${1:?Expected 12-character git revision}
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

for attempt in {1..24}; do
  if curl -fsS --max-time 75 -D "$work/headers" -o /dev/null "$site/up" &&
    tr -d '\r' < "$work/headers" | grep -qi "^x-release: $release$"; then
    break
  fi
  if [[ $attempt == 24 ]]; then
    echo "Could not confirm release $release on $site/up" >&2
    exit 1
  fi
  sleep 5
done

for route in / /blog /sitemap.xml /share/site.png /admin/sign-in; do
  echo "Checking $route"
  curl -fsS --max-time 60 --retry 2 -o "$work/response" "$site$route"
  test -s "$work/response"
done
grep -q 'class="cf-turnstile"' "$work/response"
test "$(curl -sS --max-time 15 -o /dev/null -w '%{http_code}' -d 'check=1' "$site/admin/sign-in")" = 403
test "$(curl -sS --max-time 15 -o /dev/null -w '%{http_code}' "$site/not-a-route.txt")" = 404
echo "Verified $release at $site"
