# Right-sizing a Lambda with the Well-Architected Review skill

Entry for the **Let the Agent Review You** hackathon (AWS Builder Center).

- **Video (under 3 min):** https://youtu.be/Z66D-IxF7-w
- **Article:** https://builder.aws.com/content/3MjVnyZ8ynw75DS7RXMr1pFQQ0Q/one-line-of-code-made-my-lambda-function-13x-times-faster

## What this is
A CPU-bound Python Lambda (100,000-row CSV aggregation) behind a Function URL, deployed with AWS SAM in ap-southeast-2. I ran the Agent Toolkit Well-Architected Review skill (Cost Optimization pillar) on it, acted on finding **F03** (COST06-BP01 and COST06-BP02: memory never benchmarked against other sizes), and changed one line.

## The change
```diff
-      MemorySize: 128
+      MemorySize: 1792
```

## Results (500 requests, concurrency 10, identical script)
| | Before (128 MB) | After (1792 MB) | Change |
|---|---|---|---|
| Avg billed duration | 8,823 ms | 674 ms | 13.1x faster |
| p50 / p95 | 9,122 / 9,532 ms | 654 / 741 ms | about 13x |
| Est. cost per 1M invocations | $17.73 | $18.94 | +6.8% |
| Caller-side average (`hey`) | 9.23 s | 1.12 s | 8.2x faster |
| HTTP 200 (of 500) | 500 | 500 | no errors |

Output is identical before and after (hash with the `timings_ms` field removed). Costs are estimates; the absolute values are about 4.6% low, but both runs share the same factor.

## The review
The full report is in `reviews/wa-review-before.md` (run ID `20261127T000000Z-k7c2`, 33 of 33 best practices read, spot-check 9 of 9 passed).

## Files
- `template.yaml`, `src/` : the SAM app
- `bench.sh` : load test + CloudWatch Logs Insights query + cost estimate
- `compare.sh` : before/after comparison table
- `results/` : raw before and after results

## Reproduce
```bash
sam build && sam deploy --guided
URL="https://<id>.lambda-url.<region>.on.aws/"   # replace with your own Function URL
bash bench.sh "$URL" compute-demo before-128mb 500 10
# change MemorySize, then: sam build && sam deploy
bash bench.sh "$URL" compute-demo after-1792mb 500 10
bash compare.sh
```
The Function URL is intentionally not included. Deploy your own and delete the stack afterwards (`sam delete`).

## Limits
Synthetic workload, one function, one run of 500 requests per configuration. arm64 was not tested.
