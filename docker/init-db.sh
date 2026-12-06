#!/bin/bash
# One-shot database setup for docker-compose.yml: builds Hospital once and sets the password of the app login (D-51). xd
set -eu
SQLCMD=$(ls /opt/mssql-tools18/bin/sqlcmd /opt/mssql-tools/bin/sqlcmd 2>/dev/null | head -1)
[ -n "$SQLCMD" ] || { echo "sqlcmd not found in the image"; exit 1; }
case "$APP_DB_PASSWORD" in *\'*|*\"*|*\$*|*\\*) echo "APP_DB_PASSWORD must not contain quotes, \$ or backslash"; exit 1;; esac
run() { "$SQLCMD" -S "$DB_HOST" -U sa -P "$MSSQL_SA_PASSWORD" -C -b "$@"; }
exists=$(run -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.databases WHERE name = N'Hospital'" | tr -d '[:space:]')
# A completed build leaves the extended property build_complete on the database; without it the database is partial (interrupted build). xd
marked() { run -d Hospital -h -1 -W -Q "SET NOCOUNT ON; SELECT COUNT(*) FROM sys.extended_properties WHERE class = 0 AND name = N'build_complete'" 2>/dev/null | tr -d '[:space:]' || true; }
# After a restart Hospital can still be in recovery: wait until it is ONLINE (up to 2 minutes) before judging it. xd
wait_online() {
  for _ in $(seq 1 60); do
    st=$(run -h -1 -W -Q "SET NOCOUNT ON; SELECT CAST(DATABASEPROPERTYEX(N'Hospital', 'Status') AS varchar(20))" 2>/dev/null | tr -d '[:space:]' || true)
    [ "$st" = "ONLINE" ] && return 0
    sleep 2
  done
  return 1
}
if [ "$exists" = "0" ]; then
  echo "Building Hospital from hospital_completo.sql ..."
  run -I -i /db/hospital_completo.sql > /tmp/build.out 2>&1 || { tail -30 /tmp/build.out; echo "Build failed: run npm run demo:reset"; exit 1; }
  run -d Hospital -Q "EXEC sys.sp_addextendedproperty @name = N'build_complete', @value = N'1'"
  echo "Hospital built."
else
  wait_online || { echo "ERROR: Hospital did not come ONLINE in 2 minutes (it may still be recovering). Could not check it: run npm run demo again. Do NOT reset."; exit 1; }
  m=$(marked)
  if [ "$m" = "1" ]; then
    echo "Hospital already built; build skipped."
  elif [ "$m" = "0" ]; then
    echo "ERROR: the Hospital database exists but its build was not completed (interrupted build). Run: npm run demo:reset"
    exit 1
  else
    echo "ERROR: could not check the build mark of Hospital (got '$m'): run npm run demo again. Do NOT reset."
    exit 1
  fi
fi
run -I -v APP_PW="$APP_DB_PASSWORD" -Q "ALTER LOGIN app_hospital WITH PASSWORD = N'\$(APP_PW)'"
echo "Login app_hospital ready."
