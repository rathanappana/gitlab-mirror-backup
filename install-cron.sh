#!/usr/bin/env bash
# Installs (or updates) the cron entry that runs mirror-backup.sh.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$SCRIPT_DIR/.env"

[[ -f "$ENV_FILE" ]] || { echo "Missing $ENV_FILE, copy .env.example first." >&2; exit 1; }
# shellcheck disable=SC1090
set -a; source "$ENV_FILE"; set +a
: "${CRON_SCHEDULE:?set in .env}"

MARKER="# gitlab-backup:mirror-backup"
CRON_LINE="$CRON_SCHEDULE $SCRIPT_DIR/mirror-backup.sh $MARKER"

( crontab -l 2>/dev/null | grep -vF "$MARKER" ; echo "$CRON_LINE" ) | crontab -

echo "Installed cron: $CRON_LINE"
