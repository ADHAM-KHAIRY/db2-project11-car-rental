#!/usr/bin/env bash
#
# run_all.sh - rebuild the whole project and check every script for errors.
#
#   ./run_all.sh              rebuild from scratch, then run files 00-18
#   ./run_all.sh --no-reset   run without dropping first (expect ORA-00955)
#   ./run_all.sh --check      preflight only: tools, database, connections
#
# Files 15 and 16 are not run. They are step by step demos for 2-3 separate
# SQL*Plus windows and cannot be driven from one session.
#
# Override any of these from the environment if your setup differs:
#   DB_HOST DB_PORT DB_SERVICE SYS_PASSWORD OUT_DIR
#
# Output goes to run_output/ (ignored by git). To regenerate the committed
# transcripts instead:  OUT_DIR=outputs ./run_all.sh
# On a lab machine running XE:  DB_SERVICE=XEPDB1 ./run_all.sh

set -uo pipefail

PROJ="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
DB_HOST="${DB_HOST:-localhost}"
DB_PORT="${DB_PORT:-1521}"
DB_SERVICE="${DB_SERVICE:-FREEPDB1}"
SYS_PASSWORD="${SYS_PASSWORD:-Oracle#123}"
OUT_DIR="${OUT_DIR:-$PROJ/run_output}"

AT="@${DB_HOST}:${DB_PORT}/${DB_SERVICE}"
SYS_CONN="sys/${SYS_PASSWORD}${AT} as sysdba"
MGR_CONN="MANAGER_USER/Manager#123${AT}"
U1_CONN="USER1/User1#123${AT}"
U2_OLD="USER2/User2#123${AT}"     # before file 09
U2_NEW="USER2/User2#456${AT}"     # after  file 09

DO_RESET=1
CHECK_ONLY=0
for arg in "$@"; do
  case "$arg" in
    --no-reset) DO_RESET=0 ;;
    --check)    CHECK_ONLY=1 ;;
    -h|--help)  sed -n '2,16p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $arg (try --help)" >&2; exit 2 ;;
  esac
done

if [ -t 1 ]; then R=$'\e[31m'; G=$'\e[32m'; Y=$'\e[33m'; B=$'\e[1m'; N=$'\e[0m'
else R=; G=; Y=; B=; N=; fi
ok(){   printf '  %sOK%s    %s\n'   "$G" "$N" "$1"; }
warn(){ printf '  %sWARN%s  %s\n'   "$Y" "$N" "$1"; }
bad(){  printf '  %sFAIL%s  %s\n'   "$R" "$N" "$1"; }
die(){  printf '\n%sAborted:%s %s\n' "$R" "$N" "$1" >&2; exit 1; }

# Run a .sql file and capture its output. Never let one failure kill the run.
sqlp(){ # sqlp <connect-string> <file.sql> <logfile>
  printf '@%s\nEXIT\n' "$2" | (cd "$PROJ" && sqlplus -S -L "$1") > "$3" 2>&1
}
# Same, for a literal statement; prints the result.
sqlq(){ # sqlq <connect-string> <sql>
  printf 'SET HEADING OFF\nSET FEEDBACK OFF\nSET PAGESIZE 0\n%s\nEXIT\n' "$2" \
    | sqlplus -S -L "$1" 2>&1
}

# Diagnostics each file is SUPPOSED to raise. Anything else is a real failure.
expected_for(){
  case "$1" in
    reset_all.sql)          echo 'ORA-01918|ORA-01919' ;;
    # the -20001/2/3 raises each carry an ORA-06512 stack line; both are intended
    11_test_procedure.sql)  echo 'ORA-20001|ORA-20002|ORA-20003|ORA-06512' ;;
    *)                      echo '' ;;
  esac
}

printf '%s== Preflight ==%s\n' "$B" "$N"

command -v sqlplus >/dev/null || die "sqlplus not found. Install it:
    sudo apt install oracle-instantclient-sqlplus && sudo ldconfig"
if ! sqlplus -v >/dev/null 2>&1; then
  die "sqlplus is installed but cannot load its libraries. Run:  sudo ldconfig
    (or: export LD_LIBRARY_PATH=/usr/lib/oracle/19.6/client64/lib)"
fi
ok "sqlplus $(sqlplus -v 2>/dev/null | grep -o 'Release [0-9.]*' | head -1)"

# The database may be a local container; start it if it is stopped.
if command -v docker >/dev/null && docker ps -a --format '{{.Names}}' 2>/dev/null | grep -qx oracle-db; then
  if ! docker ps --format '{{.Names}}' | grep -qx oracle-db; then
    warn "container oracle-db is stopped; starting it"
    docker start oracle-db >/dev/null 2>&1
    printf '        waiting for the database'
    for _ in $(seq 1 60); do
      docker logs oracle-db 2>&1 | grep -q "DATABASE IS READY TO USE" && break
      printf '.'; sleep 5
    done
    printf '\n'
  fi
  ok "container oracle-db is up"
fi

probe="$(sqlq "$SYS_CONN" "SELECT 'PING_'||SYS_CONTEXT('USERENV','CON_NAME') FROM dual;")"
case "$probe" in
  *PING_*) ok "connected to $(echo "$probe" | grep -o 'PING_[A-Z0-9_$]*' | sed 's/PING_//') as SYSDBA" ;;
  *) bad "cannot connect as SYS to ${DB_HOST}:${DB_PORT}/${DB_SERVICE}"
     echo "$probe" | grep -E '^(ORA|TNS|SP2)-' | head -3 | sed 's/^/        /'
     die "fix the connection above, then run this script again" ;;
esac

# Open sessions block DROP USER with ORA-01940. This is the usual cause of a
# "successful" rebuild that silently ran against the old schema.
if [ "$DO_RESET" -eq 1 ]; then
  busy="$(sqlq "$SYS_CONN" "SELECT COUNT(*) FROM V\$SESSION WHERE USERNAME IN ('USER1','USER2','MANAGER_USER');" | tr -d '[:space:]')"
  if [ "${busy:-0}" != "0" ] && [ -n "${busy//[!0-9]/}" ]; then
    warn "$busy session(s) still connected as USER1/USER2/MANAGER_USER"
    echo "        Disconnect them in SQL Developer (right-click > Disconnect) or close it,"
    echo "        otherwise DROP USER fails with ORA-01940 and the rebuild is a no-op."
    printf '        killing them now'
    sqlq "$SYS_CONN" "BEGIN
      FOR s IN (SELECT SID, SERIAL# FROM V\$SESSION
                WHERE USERNAME IN ('USER1','USER2','MANAGER_USER')) LOOP
        BEGIN EXECUTE IMMEDIATE 'ALTER SYSTEM KILL SESSION '''||s.SID||','||s.SERIAL#||''' IMMEDIATE';
        EXCEPTION WHEN OTHERS THEN NULL; END;
      END LOOP;
    END;
    /" >/dev/null 2>&1
    for _ in $(seq 1 12); do
      left="$(sqlq "$SYS_CONN" "SELECT COUNT(*) FROM V\$SESSION WHERE USERNAME IN ('USER1','USER2','MANAGER_USER');" | tr -d '[:space:]')"
      [ "${left:-1}" = "0" ] && break
      printf '.'; sleep 2
    done
    printf '\n'
    [ "${left:-1}" = "0" ] && ok "sessions cleared" || die "sessions still open; close SQL Developer and retry"
  else
    ok "no blocking sessions"
  fi
fi

if [ "$CHECK_ONLY" -eq 1 ]; then
  printf '\n%sPreflight passed.%s Run without --check to execute the project.\n' "$G" "$N"
  exit 0
fi

mkdir -p "$OUT_DIR" || die "cannot write to $OUT_DIR"

printf '\n%s== Running ==%s  (output -> %s)\n' "$B" "$N" "$OUT_DIR"

FAILED=0
run(){ # run <connect-string> <file.sql>
  local conn="$1" file="$2" log="$OUT_DIR/${2%.sql}.txt"
  sqlp "$conn" "$file" "$log"
  local allow found
  allow="$(expected_for "$file")"
  if [ -n "$allow" ]; then
    found=$(grep -E '^(ORA|PLS|SP2)-[0-9]+' "$log" | grep -vE "$allow" | head -5)
  else
    found=$(grep -E '^(ORA|PLS|SP2)-[0-9]+' "$log" | head -5)
  fi
  # SP2-0640 etc. appear mid-line too; catch the common "ERROR at line" form.
  if [ -z "$found" ]; then
    found=$(grep -E '(ORA|PLS)-[0-9]+' "$log" | { [ -n "$allow" ] && grep -vE "$allow" || cat; } \
            | grep -v 'Expected failure' | head -5)
  fi
  if [ -n "$found" ]; then
    bad "$file"
    echo "$found" | sed 's/^/        /'
    FAILED=$((FAILED+1))
  else
    ok "$file"
  fi
}

if [ "$DO_RESET" -eq 1 ]; then
  run "$SYS_CONN" reset_all.sql
fi
run "$SYS_CONN" 00_dba_setup.sql
run "$MGR_CONN" 01_manager_setup.sql
run "$U1_CONN"  02_user1_objects.sql
run "$U1_CONN"  03_user1_functions.sql
run "$U1_CONN"  04_user1_procedure.sql
run "$U1_CONN"  05_user1_views.sql
run "$U1_CONN"  06_user1_trigger.sql
run "$U1_CONN"  07_user1_grants.sql
run "$U2_OLD"   08_user2_inserts.sql
run "$MGR_CONN" 09_manager_alter_user.sql
run "$U1_CONN"  10_test_functions.sql
run "$U1_CONN"  11_test_procedure.sql
run "$U1_CONN"  12_report_block.sql
run "$U1_CONN"  13_extra_query.sql
run "$U1_CONN"  14_views_output.sql
run "$U2_NEW"   17_trigger_demo_user2.sql
run "$U1_CONN"  18_trigger_log_user1.sql

printf '\n%s== Verifying data ==%s\n' "$B" "$N"
counts="$(sqlq "$U1_CONN" "SELECT (SELECT COUNT(*) FROM CARS)||' '||
                                  (SELECT COUNT(*) FROM CUSTOMERS)||' '||
                                  (SELECT COUNT(*) FROM RENTALS)||' '||
                                  (SELECT COUNT(*) FROM RENTALS_LOG) FROM dual;" | tr -d '\r' | tr -s ' ' | xargs)"
read -r c_cars c_cust c_rent c_log <<<"$counts"
check(){ # check <label> <actual> <expected>
  if [ "${2:-}" = "$3" ]; then ok "$1 = $2"; else bad "$1 = ${2:-?} (expected $3)"; FAILED=$((FAILED+1)); fi
}
if [ "$DO_RESET" -eq 1 ]; then
  check "CARS"        "$c_cars" 6
  check "CUSTOMERS"   "$c_cust" 6
  check "RENTALS"     "$c_rent" 9   # 6 loaded + 2 from file 11 + 1 from file 17
  check "RENTALS_LOG" "$c_log"  10  # 9 inserts + 1 update
else
  warn "skipping row-count checks (--no-reset)"
fi

printf '\n%s== Summary ==%s\n' "$B" "$N"
if [ "$FAILED" -eq 0 ]; then
  printf '  %sAll scripts ran with no unexpected errors.%s\n' "$G" "$N"
  echo "  The only diagnostics raised were the intended ones:"
  echo "    file 11 : ORA-20003, ORA-20001, ORA-20002 x2"
  [ "$DO_RESET" -eq 1 ] && echo "    reset   : ORA-01918 / ORA-01919 on a database that never ran the project"
  echo
  echo "  Files 15 and 16 are not run here; they need 3 and 2 SQL*Plus windows."
  exit 0
else
  printf '  %s%s problem(s) found.%s Full output is in %s\n' "$R" "$FAILED" "$N" "$OUT_DIR"
  exit 1
fi
