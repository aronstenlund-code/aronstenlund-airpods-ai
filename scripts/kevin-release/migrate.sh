#!/usr/bin/env bash
# Kevin release (2026-12-12): applies the migrations in RELEASE_MIGRATIONS (in order) that are not yet recorded in
# supabase_migrations.schema_migrations, each in one transaction with its check (scripts/kevin-migrate/checks), exactly
# as kevin-migrate.yml does. Stops at the first error. DRY=1 only prints what would be applied.
# Also: ROLLBACK=<version> runs scripts/kevin-release/rollback/<version>.sql instead (it refuses if data would be lost).
set -eo pipefail
api="https://api.supabase.com/v1/projects/${PROJECT_REF:?}/database/query"
run_sql() {  # $1 = SQL; prints HTTP code and answer; fails on non-2xx
  jq -n --arg q "$1" '{query: $q}' > req.json
  code=$(curl -s -o body.json -w "%{http_code}" -X POST "$api" \
    -H "Authorization: Bearer ${SUPABASE_ACCESS_TOKEN:?}" -H "content-type: application/json" --data @req.json)
  echo "HTTP $code"; jq -c . body.json 2>/dev/null | head -c 4000 || head -c 600 body.json; echo
  rm -f req.json
  [ "${code:0:1}" = "2" ]
}
if [ -n "${ROLLBACK:-}" ]; then
  [[ "$ROLLBACK" =~ ^[0-9]{14}$ ]] || { echo "bad version"; exit 1; }
  f="scripts/kevin-release/rollback/$ROLLBACK.sql"; [ -f "$f" ] || { echo "no rollback file $f"; exit 1; }
  echo "== rollback $ROLLBACK"
  run_sql "begin;
$(cat "$f")
commit;"
  run_sql "select version from supabase_migrations.schema_migrations where version = '$ROLLBACK'"
  exit 0
fi
run_sql "select version from supabase_migrations.schema_migrations order by version desc limit 50" > applied.txt || { cat applied.txt; exit 1; }
cat applied.txt
for file in ${RELEASE_MIGRATIONS:?}; do
  [[ "$file" =~ ^([0-9]{14})_([a-z0-9_]+)\.sql$ ]] || { echo "bad file name $file"; exit 1; }
  version="${BASH_REMATCH[1]}"; name="${BASH_REMATCH[2]}"
  path="backend/supabase/migrations/$file"; [ -f "$path" ] || { echo "missing $path"; exit 1; }
  if grep -q "\"$version\"" applied.txt; then echo "== $file: already applied"; continue; fi
  if [ "${DRY:-0}" = "1" ]; then echo "== $file: WOULD apply (dry run)"; continue; fi
  echo "== applying $file"
  run_sql "begin;
$(cat "$path")
insert into supabase_migrations.schema_migrations (version, name) values ('$version', '$name') on conflict (version) do nothing;
commit;"
  check="scripts/kevin-migrate/checks/$version.sql"
  if [ -f "$check" ]; then echo "== check $version"; run_sql "$(cat "$check")"; fi
done
rm -f body.json applied.txt
