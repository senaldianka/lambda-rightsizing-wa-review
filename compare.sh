#!/usr/bin/env bash
set -euo pipefail
get()  { jq -r --arg f "$2" '.results[0][] | select(.field==$f) | .value' "results/$1-insights.json" | tr -d '\r'; }
cost() { tr -d '\r' < "results/$1-cost.txt" | grep -o 'Estimated cost per 1M invocations: \$[0-9.]*' | grep -o '[0-9.]*$'; }
ok()   { tr -d '\r' < "results/$1-hey.txt" | grep -oE '\[200\][[:space:]]+[0-9]+' | grep -oE '[0-9]+$'; }
B=before-128mb; A=after-1792mb
bb=$(get $B avg_billed_ms); ab=$(get $A avg_billed_ms)
bc=$(cost $B); ac=$(cost $A)
printf "\n%-30s %14s %14s\n" "" "BEFORE 128 MB" "AFTER 1792 MB"
printf "%-30s %14.0f %14.0f\n" "Avg billed duration (ms)" "$bb" "$ab"
printf "%-30s %14.0f %14.0f\n" "p50 duration (ms)" "$(get $B p50_ms)" "$(get $A p50_ms)"
printf "%-30s %14.0f %14.0f\n" "p95 duration (ms)" "$(get $B p95_ms)" "$(get $A p95_ms)"
printf "%-30s %14s %14s\n" "Est. cost per 1M invocations" "\$$bc" "\$$ac"
printf "%-30s %14s %14s\n" "HTTP 200 responses (of 500)" "$(ok $B)" "$(ok $A)"
awk -v bb="$bb" -v ab="$ab" -v bc="$bc" -v ac="$ac" 'BEGIN{
  printf "\nSpeedup (billed time):  %.1fx faster\n", bb/ab
  printf "Estimated cost change:  %+.1f%%\n\n", (ac/bc-1)*100 }'
