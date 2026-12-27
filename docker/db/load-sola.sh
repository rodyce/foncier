#!/bin/bash
# Same steps as database/create_database.sh, run by the PostgreSQL image when
# its data directory is empty. As there, SQL errors do not stop the load.
set -euo pipefail

src=/opt/sola-db
work=$(mktemp -d)
log="$work/load.log"

# The test data is many single-row inserts. Not waiting for the disk after each
# one is safe here: an interrupted load is started again from scratch.
export PGOPTIONS="-c synchronous_commit=off"

run() { psql --username=postgres --quiet "$@" >>"$log" 2>&1; }

echo "SOLA: creating database"
run --dbname=postgres -v dbName=sola --file="$src/database.sql"

for file in "$src"/schema/*.sql "$src"/config/*.sql; do
    echo "SOLA: running ${file#$src/}"
    run --dbname=sola --file="$file"
done

echo "SOLA: loading test data"
for file in "$src"/data/*.sql; do
    echo "SOLA: loading $(basename "$file")"
    run --dbname=sola --file="$file"
done

errors=$(grep -c 'ERROR:' "$log" || true)
echo "SOLA: load finished with $errors SQL error(s)"
grep 'ERROR:' "$log" | head -20 || true
rm -rf "$work"
