#!/usr/bin/env bash
# Create the PostgreSQL database if it does not exist, then apply schema.sql, seed.sql (countries)
# and seed_demo.sql (customers and delivery notes, loaded only into empty tables).
# Idempotent. Connects as the current OS user to PGHOST:PGPORT (default localhost:5432), with
# the password of ~/.pgpass, like the Genero runtime does with the source of fglprofile.
#   build_db.sh [dbname] [--reset]     --reset drops the database first (closing its connections)
set -euo pipefail
export PGHOST="${PGHOST:-localhost}" PGPORT="${PGPORT:-5432}"
DB="${1:-arc_demo}"
HERE="$(cd "$(dirname "$0")" && pwd)"
if [ "${2:-}" = "--reset" ]; then
  dropdb --if-exists --force "$DB"
fi
if ! psql -d postgres -Atc "SELECT 1 FROM pg_database WHERE datname = '$DB'" 2>/dev/null | grep -q 1; then
  # Spanish collation from ICU: the postgres Docker image does not have the es_ES.UTF-8 locale
  createdb -E UTF8 -T template0 --locale=C.UTF-8 --locale-provider=icu --icu-locale=es-ES "$DB"
  echo "   created database $DB"
fi
PGOPTIONS='-c client_min_messages=warning' psql -v ON_ERROR_STOP=1 -q -d "$DB" -f "$HERE/schema.sql" -f "$HERE/seed.sql" -f "$HERE/seed_demo.sql"
echo "   database $DB ready: $(psql -d "$DB" -Atc "SELECT (SELECT count(*) FROM paises) || ' paises, ' || (SELECT count(*) FROM clientes) || ' clientes, ' || (SELECT count(*) FROM albaranes) || ' albaranes'")"
