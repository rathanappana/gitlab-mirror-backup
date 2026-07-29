#!/usr/bin/env bash
# Mirror-clones/updates every repo visible to GITLAB_TOKEN on GITLAB_URL.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/.env"

if [[ ! -f "$ENV_FILE" ]]; then
  echo "Missing $ENV_FILE. Copy .env.example to .env and fill it in." >&2
  exit 1
fi
# shellcheck disable=SC1090
set -a; source "$ENV_FILE"; set +a

: "${GITLAB_URL:?set in .env}"
: "${GITLAB_TOKEN:?set in .env}"
: "${MIRROR_DIR:?set in .env}"
: "${LOG_DIR:?set in .env}"

mkdir -p "$MIRROR_DIR" "$LOG_DIR"
LOG_FILE="$LOG_DIR/$(date +%Y-%m-%d_%H%M%S).log"
FAILED=0

log() { echo "$(date '+%F %T') $*" | tee -a "$LOG_FILE"; }

log "Backup run start"

page=1
while :; do
  resp="$(curl -sf --header "PRIVATE-TOKEN: $GITLAB_TOKEN" \
    "$GITLAB_URL/api/v4/projects?per_page=100&page=$page&membership=false&simple=true")" || {
    log "ERROR: API request failed on page $page"
    FAILED=1
    break
  }

  count="$(echo "$resp" | jq 'length')"
  [[ "$count" -eq 0 ]] && break

  while IFS=$'\t' read -r path_with_namespace ssh_url; do
    dest="$MIRROR_DIR/$path_with_namespace.git"
    mkdir -p "$(dirname "$dest")"

    # Embed token for HTTPS auth instead of relying on ssh keys being set up.
    host="${GITLAB_URL#*://}"
    scheme="${GITLAB_URL%%://*}"
    clone_url="${scheme}://oauth2:${GITLAB_TOKEN}@${host}/${path_with_namespace}.git"

    if [[ -d "$dest" ]]; then
      git --git-dir="$dest" remote set-url origin "$clone_url"
      if git --git-dir="$dest" remote update --prune >>"$LOG_FILE" 2>&1; then
        log "OK  updated  $path_with_namespace"
      else
        log "FAIL update  $path_with_namespace"
        FAILED=1
      fi
    else
      if git clone --mirror "$clone_url" "$dest" >>"$LOG_FILE" 2>&1; then
        log "OK  cloned   $path_with_namespace"
      else
        log "FAIL clone   $path_with_namespace"
        FAILED=1
        rm -rf "$dest"
      fi
    fi
  done < <(echo "$resp" | jq -r '.[] | [.path_with_namespace, .ssh_url_to_repo] | @tsv')

  page=$((page + 1))
done

log "Backup run end, FAILED=$FAILED"
exit "$FAILED"
