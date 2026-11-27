#!/usr/bin/env bash
# Usage: ./bench.sh <function-url> <function-name> <label> [requests] [concurrency]
set -euo pipefail
export MSYS_NO_PATHCONV=1

URL="${1:?function url}"
FN="${2:?function name}"
LABEL="${3:?label e.g. before-128mb}"
N="${4:-500}"
C="${5:-10}"

PRICE_GBS="${PRICE_GBS:-0.0000166667}"
PRICE_REQ_PER_M="${PRICE_REQ_PER_M:-0.20}"

mkdir -p results
LOG_GROUP="/aws/lambda/$FN"
START=$(date +%s)

echo "== Load test: $N requests, concurrency $C =="
hey -n "$N" -c "$C" "$URL" | tee "results/$LABEL-hey.txt"

END=$(date +%s)
echo "== Waiting 60s for logs =="
sleep 60

QUERY='filter @type = "REPORT"
| stats count() as invocations,
        pct(@duration, 50) as p50_ms,
        pct(@duration, 95) as p95_ms,
        avg(@billedDuration) as avg_billed_ms,
        max(@maxMemoryUsed/1024/1024) as max_mem_mb,
        max(@memorySize/1024/1024) as configured_mb,
        count(@initDuration) as cold_starts,
        avg(@initDuration) as avg_init_ms'

QID=$(aws logs start-query --log-group-name "$LOG_GROUP" \
  --start-time "$START" --end-time "$((END + 90))" \
  --query-string "$QUERY" --query queryId --output text)

echo "== Waiting for CloudWatch Insights query =="

while true; do
  STATUS=$(aws logs get-query-results \
    --query-id "$QID" \
    --query status \
    --output text)

  echo "Insights status: $STATUS"

  case "$STATUS" in
    Complete) break ;;
    Failed|Cancelled|Timeout)
      echo "CloudWatch query ended with status: $STATUS"
      exit 1
      ;;
    *) sleep 2 ;;
  esac
done

aws logs get-query-results --query-id "$QID" --output json > "results/$LABEL-insights.json"

echo "== Results ($LABEL) =="

jq -r '.results[0] | map({(.field): .value}) | add' \
  "results/$LABEL-insights.json"

BILLED=$(jq -r '.results[0][] | select(.field=="avg_billed_ms") | .value' "results/$LABEL-insights.json")
MEM=$(jq -r '.results[0][] | select(.field=="configured_mb") | .value' "results/$LABEL-insights.json")

awk -v b="$BILLED" -v m="$MEM" -v p="$PRICE_GBS" -v r="$PRICE_REQ_PER_M" 'BEGIN {
  gbs = (m/1024) * (b/1000);
  cost = gbs * 1000000 * p + r;
  printf "\nGB-seconds per invocation: %.4f\nEstimated cost per 1M invocations: $%.2f\n", gbs, cost
}' | tee "results/$LABEL-cost.txt"

echo "== Benchmark complete: $LABEL =="
