# gitlab-backup

Mirror-clones every repo on a GitLab instance to local disk (or any mounted
path), incrementally, on a cron schedule. Portable — clone this repo anywhere,
configure `.env`, run `install-cron.sh`.

## Setup

### 1. Create Personal Access Token (PAT)

Use dedicated GitLab user `backup` with **admin privileges** (admin needed so
token sees every private/internal repo on instance, not just ones it's a
member of).

1. Log into GitLab **as `backup` user**.
2. Top-right avatar → **Edit profile** → **Access Tokens**
   (or direct: `<GITLAB_URL>/-/user_settings/personal_access_tokens`).
3. Fill form:
   - **Token name**: e.g. `repo-mirror-backup`
   - **Expiration date**: required by GitLab — note it, renew before expiry
     or cron silently starts failing.
   - **Scopes**: check only
     - `read_api`
     - `read_repository`
     (don't tick full `api` or `write_repository` — least privilege, script
     only reads, admin account doesn't need broader token scope too).
4. Click **Create personal access token**.
5. Token shown **once** — copy immediately. Can't view again after leaving
   page, only regenerate if lost.

### 2. Configure project

1. `cp .env.example .env` and fill in `GITLAB_URL`, `GITLAB_TOKEN` (the PAT
   from above), `MIRROR_DIR`, `LOG_DIR`, `CRON_SCHEDULE`.
2. `chmod 600 .env` (contains the token).
3. `./install-cron.sh` — installs/updates the cron entry, idempotent, safe to
   rerun after changing `.env`.

## Run manually

```
./mirror-backup.sh
```

First run does a full `git clone --mirror` per repo. Later runs do
`git remote update --prune`, only pulling deltas.

## Notes

- Never commit `.env`
- Token rotates? Just update `.env`, next run picks it up automatically
  (script refreshes remote URL every run).
