#!/usr/bin/env bash
set -euo pipefail

container="${1:-}"
user="${2:-}"
pass="${3:-}"

if [[ -z "$container" || -z "$user" || -z "$pass" ]]; then
  echo "usage: $0 <container> <user> <pass>" >&2
  exit 2
fi

if ! command -v docker >/dev/null 2>&1; then
  echo "[smoke] docker is not available" >&2
  exit 2
fi

if ! docker inspect "$container" >/dev/null 2>&1; then
  echo "[smoke] container not found: $container" >&2
  exit 2
fi

# GET returns dashboard configuration; computed statistics use the CSRF-protected POST route.
url="http://localhost/index.php/apps/opsdash/overview/load?range=week&offset=0"

if docker exec "$container" sh -lc 'command -v jq >/dev/null 2>&1' ; then
  docker exec "$container" sh -lc \
    "curl -sS -u \"$user:$pass\" -H 'OCS-APIREQUEST: true' \"$url\" | jq -e '.ok==true and (.calendars|type==\"array\") and (.widgets|type==\"object\")' >/dev/null"
else
  docker exec "$container" sh -lc \
    "curl -sS -u \"$user:$pass\" -H 'OCS-APIREQUEST: true' \"$url\" | php -r '\$p = json_decode(stream_get_contents(STDIN), true); exit(is_array(\$p) && (\$p[\"ok\"] ?? false) === true && is_array(\$p[\"calendars\"] ?? null) && is_array(\$p[\"widgets\"] ?? null) ? 0 : 1);'"
fi

echo "[smoke] ok"

