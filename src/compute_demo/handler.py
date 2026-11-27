"""
compute_demo/handler.py

Generates a deterministic synthetic CSV (~100,000 rows, ~5 MB) in memory,
parses it with the csv module, aggregates totals and averages per category,
sorts the results, and returns a small JSON summary.

No third-party dependencies. The incoming event is ignored.
The output is deterministic: the same seed always produces the same result.
"""

import csv
import io
import json
import random
import time


CATEGORIES = ["alpha", "beta", "gamma", "delta", "epsilon",
              "zeta", "eta", "theta", "iota", "kappa"]

NUM_ROWS = 100_000
RANDOM_SEED = 42


def _generate_csv() -> str:
    """Return a CSV string with NUM_ROWS data rows (deterministic)."""
    rng = random.Random(RANDOM_SEED)
    buf = io.StringIO()
    writer = csv.writer(buf)
    writer.writerow(["id", "category", "value", "label"])
    for i in range(1, NUM_ROWS + 1):
        category = rng.choice(CATEGORIES)
        value = round(rng.uniform(0.0, 1_000.0), 4)
        # pad label to ~20 chars so the file lands around 5 MB
        label = f"item_{i:07d}_{'x' * 12}"
        writer.writerow([i, category, value, label])
    return buf.getvalue()


def _aggregate(csv_text: str) -> list[dict]:
    """Parse CSV and return per-category totals, counts, and averages."""
    totals: dict[str, float] = {}
    counts: dict[str, int] = {}

    reader = csv.DictReader(io.StringIO(csv_text))
    for row in reader:
        cat = row["category"]
        val = float(row["value"])
        totals[cat] = totals.get(cat, 0.0) + val
        counts[cat] = counts.get(cat, 0) + 1

    results = []
    for cat in totals:
        results.append({
            "category": cat,
            "count": counts[cat],
            "total": round(totals[cat], 4),
            "average": round(totals[cat] / counts[cat], 4),
        })

    results.sort(key=lambda r: r["category"])
    return results


def handler(event, context):  # noqa: ARG001  (event intentionally ignored)
    t0 = time.perf_counter()

    csv_text = _generate_csv()
    csv_bytes = len(csv_text.encode("utf-8"))

    t1 = time.perf_counter()
    aggregation = _aggregate(csv_text)
    t2 = time.perf_counter()

    summary = {
        "rows_generated": NUM_ROWS,
        "csv_size_bytes": csv_bytes,
        "categories": aggregation,
        "timings_ms": {
            "generate": round((t1 - t0) * 1000, 2),
            "aggregate": round((t2 - t1) * 1000, 2),
            "total": round((t2 - t0) * 1000, 2),
        },
    }

    return {
        "statusCode": 200,
        "headers": {"Content-Type": "application/json"},
        "body": json.dumps(summary, indent=2),
    }
