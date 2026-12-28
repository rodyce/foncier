#!/bin/bash
# Same steps as database/create_database.sh, run by the PostgreSQL image when
# its data directory is empty. As there, SQL errors do not stop the load.
#
# Only database.sql runs as the superuser of the image. The rest is loaded as
# the role the server connects with, which is not a superuser, as it has to be
# on a managed PostgreSQL service.
set -euo pipefail

src=/opt/sola-db
work=$(mktemp -d)
log="$work/load.log"
db=sola
role=sola

# The test data is many single-row inserts. Not waiting for the disk after each
# one is safe here: an interrupted load is started again from scratch.
export PGOPTIONS="-c synchronous_commit=off"

run() { psql --username="$role" --dbname="$db" --quiet "$@" >>"$log" 2>&1; }

if [ -z "${FONCIER_DB_PASSWORD:-}" ]; then
    echo "SOLA: FONCIER_DB_PASSWORD is not set" >&2
    exit 1
fi

echo "SOLA: creating role and database"
psql --username="${POSTGRES_USER:-postgres}" --dbname=postgres --quiet \
    -v dbName="$db" -v roleName="$role" --file="$src/database.sql"

for file in "$src"/schema/*.sql; do
    echo "SOLA: running ${file#$src/}"
    run --file="$file"
done

# Foreign keys and triggers are off while data is loaded, see fn_triggerall
run --command="SELECT fn_triggerall(false)"

for file in "$src"/config/*.sql; do
    echo "SOLA: running ${file#$src/}"
    run --file="$file"
done

echo "SOLA: loading test data"
for file in "$src"/data/*.sql; do
    echo "SOLA: loading $(basename "$file")"
    run --file="$file"
done

echo "SOLA: restoring foreign keys and triggers"
run --command="SELECT fn_triggerall(true)"

errors=$(grep -c 'ERROR:' "$log" || true)
echo "SOLA: load finished with $errors SQL error(s)"
grep 'ERROR:' "$log" | head -20 || true
rm -rf "$work"
