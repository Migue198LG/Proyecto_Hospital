#!/bin/bash
# One-shot database setup for docker-compose.yml: builds Hospital once and sets the password of the app login (D-51). xd
set -eu
SQLCMD=$(ls /opt/mssql-tools18/bin/sqlcmd /opt/mssql-tools/bin/sqlcmd 2>/dev/null | head -1)
[ -n "$SQLCMD" ] || { echo "sqlcmd not found in the image"; exit 1; }
case "$APP_DB_PASSWORD" in *\'*|*\"*|*\$*|*\\*) echo "APP_DB_PASSWORD must not contain quotes, \$ or backslash"; exit 1;; esac
run() { "$SQLCMD" -S "$DB_HOST" -U sa -P "$MSSQL_SA_PASSWORD" -C -b "$@"; }
exists=$(run -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name = N'Hospital'" | tr -d '[:space:]')
if [ "$exists" = "0" ]; then
  echo "Building Hospital from hospital_completo.sql ..."
  run -I -i /db/hospital_completo.sql > /tmp/build.out 2>&1 || { tail -30 /tmp/build.out; echo "Build failed"; exit 1; }
  echo "Hospital built."
else
  echo "Hospital already exists; build skipped."
fi
run -I -v APP_PW="$APP_DB_PASSWORD" -Q "ALTER LOGIN app_hospital WITH PASSWORD = N'\$(APP_PW)'"
echo "Login app_hospital ready."
