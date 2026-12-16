#!/usr/bin/env bash
# Runs queries/01_*.sql ... 08_*.sql against the local database and compares each result
# with expected/01.csv ... 08.csv; then runs queries/09_changes.sql in a transaction that is
# rolled back, and compares what it changed with expected/after_changes.csv.
# One line per file: ok, FAIL (with the first difference) or MISSING. Exit 1 if any is not ok.
set -u
cd "$(dirname "$0")/.." || exit 1

if [ ! -d expected ] || [ ! -d queries ]; then
  echo "nothing to check yet: the queries/ and expected/ folders come with day 2"
  exit 0
fi

if ! command -v psql >/dev/null 2>&1; then
  echo "FAIL psql is not installed: this script needs the PostgreSQL client (psql) to run the queries"
  exit 1
fi

db_url=$(supabase status -o env 2>/dev/null | sed -n 's/^DB_URL="\(.*\)"$/\1/p')
db_url=${db_url:-postgresql://postgres:postgres@127.0.0.1:54322/postgres}

run_psql() {
  psql -X -q -At -F, -v ON_ERROR_STOP=1 "$db_url" "$@"
}

if ! run_psql -c 'select 1' >/dev/null 2>&1; then
  echo "FAIL cannot reach the database at $db_url: start it with supabase db start"
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
status=0

# Prints the first difference between two files, or nothing when they are the same.
first_difference() {
  awk -v want="$1" -v got="$2" 'BEGIN {
    while ((getline line < want) > 0) { sub(/\r$/, "", line); w[++nw] = line }
    while ((getline line < got) > 0) { sub(/\r$/, "", line); g[++ng] = line }
    for (i = 1; i <= nw || i <= ng; i++) {
      if (i > nw) { printf "line %d expected no more rows got \"%s\"\n", i, g[i]; exit }
      if (i > ng) { printf "line %d expected \"%s\" got no more rows\n", i, w[i]; exit }
      if (w[i] != g[i]) { printf "line %d expected \"%s\" got \"%s\"\n", i, w[i], g[i]; exit }
    }
  }'
}

# check FILE EXPECTED [psql arguments]: runs psql, then prints one line about FILE.
check() {
  file=$1 expected=$2
  shift 2
  if ! run_psql "$@" >"$work/got" 2>"$work/err"; then
    error=$(grep -m 1 'ERROR' "$work/err" || head -n 1 "$work/err")
    echo "FAIL $file: $(printf '%s\n' "$error" | sed 's/^psql:[^:]*:\([0-9][0-9]*\): /line \1: /')"
    status=1
    return
  fi
  difference=$(first_difference "$expected" "$work/got")
  if [ -n "$difference" ]; then
    echo "FAIL $file: $difference"
    status=1
  else
    echo "ok $file"
  fi
}

query_file() {  # the first queries/NN_*.sql, or nothing
  for f in queries/"$1"_*.sql; do
    if [ -e "$f" ]; then
      echo "$f"
      return
    fi
  done
}

for n in 01 02 03 04 05 06 07 08; do
  file=$(query_file "$n")
  if [ -z "$file" ]; then
    echo "MISSING queries/${n}_*.sql"
    status=1
  else
    check "$file" "expected/$n.csv" -f "$file"
  fi
done

# Rows created by 09 belong to the first user of the seed (day 3), as if he had run it.
as_first_user="do \$\$ begin perform set_config('request.jwt.claims',
  coalesce((select json_build_object('sub', id)::text from auth.users order by email limit 1), ''),
  true); end \$\$"
after_changes="select item, value from (
  select 1, 'annecy_companies', coalesce(string_agg(name, ' | ' order by name), '')
    from companies where city = 'Annecy'
  union all
  select 2, 'done_follow_ups', count(*)::text from follow_ups where done
  union all
  select 3, 'old_email_contacts', count(*)::text from contacts where email = 'old@example.test'
) as t (n, item, value) order by n"

file=$(query_file 09)
if [ -z "$file" ]; then
  echo "MISSING queries/09_*.sql"
  status=1
else
  check "$file" expected/after_changes.csv \
    -c 'begin' -c "$as_first_user" -f "$file" -c "$after_changes" -c 'rollback'
fi

exit $status
