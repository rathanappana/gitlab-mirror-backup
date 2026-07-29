#!/usr/bin/env bash
# Read-only sanity check: lists every repo the token can see, with size.
# No cloning happens here, safe to run anytime.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/.env"

[[ -f "$ENV_FILE" ]] || { echo "Missing $ENV_FILE, copy .env.example first." >&2; exit 1; }
# shellcheck disable=SC1090
set -a; source "$ENV_FILE"; set +a
: "${GITLAB_URL:?set in .env}"
: "${GITLAB_TOKEN:?set in .env}"

page=1
total=0
total_bytes=0
printf '%-50s %s\n' "REPO" "SIZE (MB)"

while :; do
  resp="$(curl -sf --header "PRIVATE-TOKEN: $GITLAB_TOKEN" \
    "$GITLAB_URL/api/v4/projects?per_page=100&page=$page&membership=false&simple=false&statistics=true")" || {
    echo "ERROR: API request failed on page $page (check GITLAB_URL / GITLAB_TOKEN)" >&2
    exit 1
  }

  count="$(echo "$resp" | jq 'length')"
  [[ "$count" -eq 0 ]] && break

  while IFS=$'\t' read -r name bytes; do
    printf '%-50s %s\n' "$name" "$(awk -v b="$bytes" 'BEGIN{printf "%.2f", b/1048576}')"
  done < <(echo "$resp" | jq -r '.[] | "\(.path_with_namespace)\t\(.statistics.repository_size // 0)"')

  page_bytes="$(echo "$resp" | jq '[.[].statistics.repository_size // 0] | add')"
  total_bytes=$((total_bytes + page_bytes))
  total=$((total + count))
  page=$((page + 1))
done

echo
echo "Total repos: $total"
echo "Total size: $(awk -v b="$total_bytes" 'BEGIN{printf "%.2f", b/1048576}') MB"
