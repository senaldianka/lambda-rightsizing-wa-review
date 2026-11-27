# Lambda Rightsizing Demo

## Overview

This project demonstrates how adjusting a Lambda function's **memory allocation**
affects both **execution duration** and **cost** for a CPU-bound workload.
The `compute-demo` function generates a deterministic 100,000-row synthetic CSV
(≈ 5 MB) in memory, aggregates it, and returns a JSON summary.
Because it is pure computation with no I/O, it is an ideal candidate for
rightsizing analysis.

---

## Architecture

```
Caller (HTTP)
    │
    ▼
AWS Lambda Function URL  (AuthType: NONE)
    │
    ▼
compute-demo  (python3.12 · x86_64)
    │  generates CSV in memory  →  parses with csv module
    │  aggregates totals / averages per category
    └─ returns JSON summary  (statusCode 200)
```

No VPC, no external services, no cold-start dependencies beyond the Python
runtime itself.

---

## Before

> _Capture your baseline metrics here before making any changes._

| Metric | Value |
|---|---|
| Memory configured | 128 MB |
| Measured duration (p50) | — ms |
| Measured duration (p99) | — ms |
| Max memory used | — MB |
| Estimated cost per 1 M invocations | — USD |

Methodology: invoke the Function URL N times, collect CloudWatch
`Duration` and `Max Memory Used` from the log stream.

---

## Review Finding

> _Summarise what the CloudWatch data or AWS Compute Optimizer recommends._

- **Finding:** `MEMORY_OVER_PROVISIONED` / `MEMORY_UNDER_PROVISIONED` / other
- **Recommended memory:** — MB
- **Projected savings / performance gain:** —

---

## Change

> _Document exactly what you changed and why._

- Updated `MemorySize` in `template.yaml` from **128 MB** → **___ MB**
- Redeployed with `sam deploy`

---

## After

> _Capture the same metrics as the Before section._

| Metric | Value |
|---|---|
| Memory configured | — MB |
| Measured duration (p50) | — ms |
| Measured duration (p99) | — ms |
| Max memory used | — MB |
| Estimated cost per 1 M invocations | — USD |

---

## How to Reproduce

### Prerequisites

- AWS CLI configured (`aws configure`)
- AWS SAM CLI installed (`sam --version`)
- An S3 bucket (or let SAM create one) for deployment artefacts
- Python 3.12+

### Deploy

```bash
# 1. Build
sam build

# 2. Deploy (guided first time)
sam deploy --guided

# The stack output prints the Function URL, e.g.
# ComputeDemoUrl = https://<id>.lambda-url.<region>.on.aws/
```

### Invoke

```bash
# Replace with your actual Function URL
curl -s https://<id>.lambda-url.<region>.on.aws/ | python -m json.tool
```

### Collect metrics

```bash
# Tail the log group
sam logs -n compute-demo --stack-name <your-stack-name> --tail
```

Or open **CloudWatch → Log Groups → /aws/lambda/compute-demo** and use
**Log Insights** with:

```sql
filter @type = "REPORT"
| stats
    avg(@duration)      as avg_ms,
    pct(@duration, 99)  as p99_ms,
    max(@maxMemoryUsed) as max_mem_mb
  by bin(5m)
```

### Teardown

```bash
sam delete --stack-name <your-stack-name>
```
