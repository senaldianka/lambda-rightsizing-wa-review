# Well-Architected Review: lambda-rightsizing-demo

> **Classification: CONFIDENTIAL** — This report contains sensitive infrastructure details and unremediated findings. Restrict distribution to authorized personnel. Do not post to broadly visible channels or ticketing systems without explicit approval.

## Coverage Audit

- **Review status:** COMPLETE — 33 of 33 in-scope BPs read in full, self-checked and spot-checked
- **Run:** 20261127T000000Z-k7c2, started 2026-11-27T00:00:00Z (time approximate)
- **Review Integrity:** no embedded instructions found
- **Review mode:** pillar-scoped (pillars: cost-optimization; 33 of 307 framework BPs)
- **BP pages read:** 33 / 33 in scope (pages read in this run's own shards only)
- **Unreadable BP pages (page_unreadable):** none (cap 3)
- **Read proof (agent-checked, not machine-verified):** 33 rows with end_index == total_length and truncated false copied from the tool response, and two verbatim quotes (opening and tail) · retrieval_method: mcp_read 33, web_fetch 0
- **Read proof unverified:** none
- **Spot-check:** 9 pages re-read (fixed sample: first BP of S01 and 8 evenly spaced shards S01-S09), 9 passed, 0 shards redone; confirms quoted text appears on the page, not every row (agent-checked by the reviewing agent; sample is fixed by the shard plan)
- **Framework version source / Corpus provenance:** https://docs.aws.amazon.com/wellarchitected/latest/framework/toc-contents.json · retrieved 2026-11-27T00:00:00Z · mcp_toc_index · total_length 34791 · appendix_match: structure (top-level "Cloud Workloads" node)
- **Pillars:** 1 (cost-optimization) · **Questions:** 10 · **Best practices:** 33
- **Status distribution:** Implemented 6 · Partially Implemented 13 · Not Implemented 8 · Not Applicable 2 · Cannot Determine 4
- **Evidence ledger:** `<project folder>\aws-well-architected-review-ledger\` — 9 shard files (S01.md–S09.md), spot-check.md; each row contains URL, retrieval_method, read proof, verbatim opening and tail quotes, status, evidence, reason, and recommendation

## Executive Summary

- **Date:** 2026-11-27
- **Workload:** lambda-rightsizing-demo
- **Business Criticality:** Standard (demo/lab workload)
- **Lens Applied:** General
- **Packages Analyzed:** src/compute_demo/handler.py, template.yaml, samconfig.toml, bench.sh, results/before-128mb-insights.json, results/before-128mb-cost.txt
- **Questions Assessed:** 10 / 10 (Cost Optimization pillar)
- **Findings:** 0 Critical, 0 High, 7 Medium, 5 Low
- **Overall Maturity:** 2 — Cost practices are initiated but largely absent. The workload has an excellent foundation: fully serverless, IaC-deployed, open-source runtime, and an ongoing rightsizing investigation. However, the financial management layer — budgets, tagging, monitoring, goals, and a structured cost model across memory configurations — is essentially unbuilt.

**Key Strengths:**
- Lambda + Function URL is the ideal cost architecture: event-driven, scales to zero, no NAT gateway, no idle compute.
- SAM IaC enables repeatable, automated deployment and clean teardown.
- Python 3.12 stdlib-only workload has zero software licensing costs.
- bench.sh establishes a unit metric (cost per 1M invocations) and benchmarks the baseline configuration.
- The rightsizing investigation itself is a mature cost-optimization practice in progress.

**Key Gaps (all Medium):**
- Memory is set to 128 MB with 75.3 MB actual use (58%) but no multi-configuration comparison — the current $17.73/1M invocations baseline may not be optimal. x86_64 is configured; Graviton ARM64 offers ~20% Lambda cost reduction without code changes.
- No AWS Budgets, Cost Anomaly Detection, or proactive monitoring — unexpected cost spikes go undetected.
- No concurrency throttle — unbounded invocations could generate unlimited cost from accidental public exposure.
- No resource tags — costs cannot be allocated or attributed to this workload in Cost Explorer.

## Architecture Overview

```plantuml
@startuml lambda-rightsizing-demo
rectangle "Internet / Load Test\n(hey CLI)" as caller
rectangle "AWS Lambda\nFunction URL\n(AuthType: NONE)\nInvokeMode: RESPONSE_STREAM" as url
rectangle "compute-demo\nPython 3.12 · x86_64\n128 MB · 30s timeout\nap-southeast-2" as fn
rectangle "CloudWatch Logs\n/aws/lambda/compute-demo" as cw

caller --> url : HTTP GET
url --> fn : invoke
fn --> cw : REPORT logs
fn --> caller : JSON response (statusCode 200)
@enduml
```

**Architecture:** A single AWS Lambda function (`compute-demo`) exposed via a Function URL (`AuthType: NONE`, `InvokeMode: RESPONSE_STREAM`). The function is pure in-memory CPU work: generates a 100,000-row synthetic CSV (~5 MB), aggregates per-category statistics, and returns a ~1 KB JSON summary. No VPC, no external services, no databases, no queues.

Deployed to `ap-southeast-2` via AWS SAM. Stack: `lambda-rightsizing-demo`. Benchmarked at 128 MB: p50 duration 9.1s, avg billed 8823ms, max memory 75.3 MB (58% utilization), 10 cold starts in 500 invocations, $17.73 per 1M invocations.

## Pillar Scorecard

| Pillar | Score (1–5) | Questions Assessed | Key Strength | Key Gap |
|---|---|---|---|---|
| Cost Optimization | 2 | 10 / 10 | Serverless event-driven architecture; scales to zero; IaC deployment | No budgets, monitoring, tagging, or concurrency throttle; memory not yet data-optimized |

## Per-Question Assessment

| ID | Question | Status | Risk | Key Evidence |
|---|---|---|---|---|
| COST01 | Practice cloud financial management | Partially Implemented | Medium | No budgets, no goals, no tags (NI×3); cannot determine service-release tracking; lifecycle metadata absent |
| COST02 | Monitor cost and usage | Partially Implemented | Medium | No resource tags, no proactive monitoring; unit metric (cost/1M invocations) partially satisfies BP02 |
| COST03 | Manage the lifecycle of resources | Partially Implemented | Low | Lambda scales to zero (Implemented); no lifecycle tags; no CloudWatch log retention |
| COST04 | Plan for data transfer | Partially Implemented | Low | No VPC/NAT — architecture minimizes transfer costs; transfer not modeled in bench.sh |
| COST05 | Evaluate cost when selecting services | Partially Implemented | Medium | Excellent component selection (Lambda, Function URL, Python stdlib); no cross-functional requirements documented; no continuous analysis |
| COST06 | Select the correct resource type, size, and number | Partially Implemented | Medium | 128 MB with 75.3 MB utilization — rightsizing in progress; no Graviton evaluation; no multi-config comparison |
| COST07 | Select the best pricing model | Partially Implemented | Medium | On-demand only; no Compute Savings Plans analysis; Region selection undocumented; no third-party agreements (N/A) |
| COST08 | Manage demand and supply resources | Partially Implemented | Medium | Lambda inherently dynamic (Implemented BP03); no concurrency throttle; one-shot demand analysis only |
| COST09 | Optimize over time | Partially Implemented | Medium | Rightsizing in progress; no documented review process or continuous cadence |
| COST10 | Automate operations | Partially Implemented | Low | SAM IaC automates deployment; bench.sh and monitoring are manual; AI tools not assessed |

## BP Ledger (compact: every in-scope BP)

### Cost Optimization

| BP ID | Status | Risk |
|---|---|---|
| COST01-BP01 | Not Implemented | Medium |
| COST01-BP02 | Not Implemented | Medium |
| COST01-BP03 | Not Implemented | Low |
| COST01-BP04 | Cannot Determine | — |
| COST02-BP01 | Not Implemented | Low |
| COST02-BP02 | Partially Implemented | Low |
| COST02-BP03 | Not Implemented | Medium |
| COST03-BP01 | Not Implemented | Low |
| COST03-BP02 | Implemented | — |
| COST03-BP03 | Partially Implemented | Low |
| COST04-BP01 | Partially Implemented | Low |
| COST04-BP02 | Partially Implemented | Low |
| COST04-BP03 | Implemented | — |
| COST05-BP01 | Not Implemented | Medium |
| COST05-BP02 | Partially Implemented | Low |
| COST05-BP03 | Implemented | — |
| COST05-BP04 | Implemented | — |
| COST05-BP05 | Implemented | — |
| COST05-BP06 | Partially Implemented | Medium |
| COST06-BP01 | Partially Implemented | Medium |
| COST06-BP02 | Partially Implemented | Medium |
| COST06-BP03 | Partially Implemented | Low |
| COST06-BP04 | Not Applicable | — |
| COST07-BP01 | Partially Implemented | Medium |
| COST07-BP02 | Cannot Determine | — |
| COST07-BP03 | Not Applicable | — |
| COST08-BP01 | Partially Implemented | Low |
| COST08-BP02 | Partially Implemented | Medium |
| COST08-BP03 | Implemented | — |
| COST09-BP01 | Not Implemented | Medium |
| COST09-BP02 | Partially Implemented | Low |
| COST10-BP01 | Partially Implemented | Low |
| COST10-BP02 | Cannot Determine | — |

**Evidence ledger:** `<project folder>\aws-well-architected-review-ledger\` (9 shard files, spot-check.md)

## Critical and High Risk Findings

*No Critical or High risk findings identified.* The workload's serverless design, managed runtime, and IaC deployment eliminate the most common high-severity cost risks (idle infrastructure, unmanaged licensing, manual provisioning). All gaps are Medium or Low.

## Medium Risk Findings

**F01 — No cost budgets or proactive monitoring** (COST01-BP01, COST02-BP03)
Impact Moderate, Likelihood Medium. The desired outcome requires "budgets with defined thresholds and automated alerts that notify the right stakeholders before spend exceeds plan." Neither AWS Budgets nor Cost Anomaly Detection is configured. bench.sh:51–57 computes a one-time cost estimate but no ongoing monitoring exists. An unintended public invocation burst (the Function URL is `AuthType: NONE`) would generate unlimited cost discovered only on the monthly invoice.
*Recommendation:* Add an `AWS::Budgets::Budget` resource to template.yaml with a $5/month threshold alert. Enable Cost Anomaly Detection for Lambda with a $1 impact threshold.

**F02 — No cost optimization goals or SMART targets** (COST01-BP02)
Impact Moderate, Likelihood Medium. The desired outcome requires "cost and usage goals expressed in terms the business understands, with SMART targets." README.md contains placeholder text but no measurable targets. The rightsizing investigation has no defined success criteria.
*Recommendation:* Document a SMART target in the README Before/After section: "Reduce cost per 1M invocations below $10 (from $17.73 baseline at 128 MB) by [date] via memory rightsizing and ARM64 evaluation, within p95 latency < 10 s."

**F03 — Memory not data-optimized; no multi-configuration cost model** (COST06-BP01, COST06-BP02)
Impact Moderate, Likelihood Medium. COST06-BP02 states "AWS Lambda cost scales with allocated memory. Test to find the best cost-performance setting…AWS Graviton (Arm) processors lower cost for the same work on Lambda." Current config: 128 MB, 75.3 MB actual (58%), avg billed 8823ms, $17.73/1M. No benchmarks at 256 MB or 512 MB; no Graviton (ARM64) evaluation. COST06-BP01 anti-pattern hit: "Building a cost model once and never revisiting it as demand or pricing shifts."
*Recommendation:* Run bench.sh at 256 MB and 512 MB to find the cost-optimal setting (CPU scales with memory in Lambda; this workload is CPU-bound). Change `Architectures` to `arm64` and re-benchmark — Graviton can reduce Lambda duration by ~20% for Python compute workloads. Document results in results/ directory.

**F04 — No pricing model analysis; Compute Savings Plans not evaluated** (COST07-BP01)
Impact Moderate, Likelihood Medium. COST07-BP01 states "Compute Savings Plans apply across…AWS Lambda, which keeps the discount flexible." No pricing model analysis in bench.sh or documentation; on-demand pricing used exclusively.
*Recommendation:* Use AWS Cost Explorer Savings Plans recommendations to evaluate a 1-year Compute Savings Plan. For predictable workloads, this provides ~17% savings. Even for a demo workload, understanding pricing model options is part of the rightsizing methodology.

**F05 — Unbounded Lambda concurrency — no throttle on public Function URL** (COST08-BP02)
Impact Moderate, Likelihood Medium. COST08-BP02 states "your workload runs on capacity sized closer to average demand than to peak demand." template.yaml:20–22 configures `AuthType: NONE` with no `ReservedConcurrentExecutions`. Accidental public traffic, a scraper, or a misconfigured load test could invoke the function at the account concurrency limit, generating unbounded cost.
*Recommendation:* Add `ReservedConcurrentExecutions: 10` to ComputeDemoFunction in template.yaml, capping maximum concurrency (and cost) while still supporting the bench.sh load test at concurrency 10.

**F06 — No documented cost/performance trade-off requirements** (COST05-BP01)
Impact Moderate, Likelihood Medium. COST05-BP01 states "you document business priorities such as cost, performance, and reliability with clear weightings that teams agree on." No trade-off documentation exists; the rightsizing investigation runs without explicit constraints (e.g., acceptable latency limit at reduced memory).
*Recommendation:* Add a "Cost Requirements" section to README.md documenting: acceptable p95 latency constraint, minimum acceptable memory setting, and definition of "cost-optimal."

**F07 — No continuous cost analysis or workload review process** (COST05-BP06, COST09-BP01)
Impact Moderate, Likelihood Medium. COST09-BP01 states "you have a documented, repeatable process that defines how and when each workload is evaluated for cost optimization." COST05-BP06 anti-pattern: "Resource allocation stays static while usage patterns change." bench.sh is a one-shot tool; no recurring review schedule documented.
*Recommendation:* Document a 3-month review cadence in README: re-run bench.sh after each Lambda runtime update or pricing change; track cost/invocation trend in results/ folder with labeled timestamps.

## Low Risk Findings

| ID | Pillar | Title | Recommendation |
|---|---|---|---|
| F08 | Cost Optimization | No resource tags or lifecycle metadata (COST01-BP03, COST02-BP01, COST03-BP01) | Add Tags to ComputeDemoFunction: Environment: demo, Project: lambda-rightsizing, ExpiresAfter: [date]. Activate as cost allocation tags. |
| F09 | Cost Optimization | No automated rightsizing (Compute Optimizer) (COST06-BP03) | Enable AWS Compute Optimizer for Lambda (free); review memory recommendations quarterly. |
| F10 | Cost Optimization | CloudWatch log group lacks retention policy (COST03-BP03) | Add `AWS::Logs::LogGroup` with `RetentionInDays: 30` to template.yaml. |
| F11 | Cost Optimization | Data transfer costs not modeled in bench.sh (COST04-BP01, COST04-BP02) | Add egress estimate to bench.sh output: response_size_bytes * invocations * $0.09/GB (negligible at demo scale). |
| F12 | Cost Optimization | Manual demand analysis and operations (COST08-BP01, COST09-BP02, COST10-BP01) | After completing memory rightsizing, automate bench.sh execution in a GitHub Actions workflow triggered by deployment. |

## Cross-Pillar Trade-offs

*This is a pillar-scoped review (Cost Optimization only). Cross-pillar conflicts are noted but not evaluated:*

- **Cost vs. Security (COST08-BP02 / SEC):** Setting `ReservedConcurrentExecutions` limits cost from unbounded invocations. It also caps the blast radius if the public Function URL (`AuthType: NONE`) is abused. These goals align — throttling improves both cost and security posture.
- **Cost vs. Performance (COST06-BP02 / PERF):** Increasing Lambda memory reduces duration and may lower total cost (CPU-bound workloads) but raises per-GB-s rate. This is exactly the rightsizing trade-off under investigation. Bench at multiple settings to find the optimal point.
- **Cost vs. Reliability (COST08-BP02 / REL):** Reserved concurrency limits spikes and cost, but could cause throttling errors if set too low. Set the limit above the expected peak test concurrency (bench.sh defaults to 10) with headroom.

## Prioritize Improvements — Eisenhower Matrix

```
       HIGH IMPORTANCE
            │
  ┌─────────┼─────────┐
  │  DO     │  PLAN   │
  │  FIRST  │         │
  │F01,F02  │F04,F06  │
  │F03,F05  │F07      │
  │         │         │
──┼─────────┼─────────┼──
  │         │         │
  │DELEGATE │  DEFER  │
  │F08,F09  │F11      │
  │F10,F12  │         │
  └─────────┼─────────┘
            │
       LOW IMPORTANCE
  LOW EFFORT    HIGH EFFORT
```

| Quadrant | Action | Findings |
|---|---|---|
| **Do First** (High Importance, Low Effort) | Implement immediately | F01 (budgets + anomaly detection), F02 (SMART target), F03 (multi-config benchmark + ARM64 eval), F05 (reserved concurrency) |
| **Plan** (High Importance, High Effort) | Schedule in roadmap | F04 (Savings Plans analysis), F06 (requirements documentation), F07 (review cadence) |
| **Delegate** (Low Importance, Low Effort) | Batch and assign | F08 (tagging), F09 (Compute Optimizer), F10 (log retention), F12 (automation) |
| **Defer** (Low Importance, High Effort) | Revisit next iteration | F11 (data transfer modeling — negligible at demo scale) |

### Solution Characteristics

**F01 — Add AWS Budgets and Cost Anomaly Detection**
- **SMART goal:** Configure an AWS Budget alert at $5/month and Cost Anomaly Detection for Lambda with $1 threshold within 1 week.
- **Owner:** Developer / account owner
- **Effort:** Low (30 minutes — add 2 CloudFormation resources to template.yaml, then `sam deploy`)
- **Services:** AWS Budgets, AWS Cost Anomaly Detection

**F02 — Document SMART cost target**
- **SMART goal:** Add a "Cost Requirements" section to README.md defining success criteria for rightsizing by end of this sprint.
- **Owner:** Developer
- **Effort:** Low (documentation only — 1 hour)
- **Pattern:** Establishes the measurement baseline before optimization

**F03 — Multi-configuration benchmark + Graviton evaluation**
- **SMART goal:** Benchmark at 128/256/512 MB (x86_64) and 128/256 MB (arm64) within 2 weeks; identify and deploy the cost-optimal setting.
- **Owner:** Developer
- **Effort:** Medium (run bench.sh 5× and deploy each setting with `sam deploy`)
- **Services:** AWS Lambda, bench.sh, CloudWatch Insights
- **Expected savings:** Graviton arm64 typically reduces Lambda duration by 10–20% for Python CPU-bound workloads, translating to ~$1.50–3.50/1M invocations saving from the $17.73 baseline.

**F05 — Add reserved concurrency throttle**
- **SMART goal:** Set `ReservedConcurrentExecutions: 10` in template.yaml and redeploy within 1 day.
- **Owner:** Developer
- **Effort:** Very low (1-line IaC change + `sam deploy`)
- **Services:** AWS Lambda

## Prioritized Remediation Plan

### Quick Wins (< 1 week) — "Do First" quadrant

| Finding | Action | SMART Goal | Owner | Effort |
|---|---|---|---|---|
| F05 | Add `ReservedConcurrentExecutions: 10` to template.yaml | Deployed within 1 day | Developer | 15 min |
| F02 | Add Cost Requirements section to README.md | Done within 2 days | Developer | 1 hour |
| F01 | Add AWS Budgets ($5/month) + Cost Anomaly Detection to template.yaml | Deployed within 3 days | Developer | 30 min |
| F08 | Add Tags to ComputeDemoFunction in template.yaml | Deployed within 3 days | Developer | 15 min |
| F10 | Add `AWS::Logs::LogGroup` with RetentionInDays: 30 | Deployed within 3 days | Developer | 15 min |

### Foundation (1–4 weeks) — "Plan" quadrant

| Finding | Action | Phases | Effort | Dependencies |
|---|---|---|---|---|
| F03 | Multi-config benchmark + Graviton evaluation | Phase 1: bench at 256/512 MB x86_64. Phase 2: bench at 128/256 MB arm64. Phase 3: deploy optimal. | 2 weeks | F02 (SMART target must exist first) |
| F06 | Document cost/performance requirements | Add Requirements section to README with latency constraint and optimization target | 1 hour | F02 |
| F09 | Enable AWS Compute Optimizer for Lambda | Enable in console (zero cost) | 15 min | None |

### Strategic (1–3 months) — "Plan" quadrant (complex)

| Finding | Action | Phases | Effort | Dependencies |
|---|---|---|---|---|
| F04 | Evaluate Compute Savings Plans | Phase 1: Review Cost Explorer SP recommendations after 2 weeks of usage data. Phase 2: Purchase if steady-state usage justifies 1-year commitment. | Low | F03 (need post-rightsizing usage pattern) |
| F07 | Establish review cadence | Document 3-month review process in README; add results/ comparison log | 1 hour | F03 |

### Delegate (batch & assign) — "Delegate" quadrant

| Finding | Action | Owner | Effort |
|---|---|---|---|
| F12 | Add GitHub Actions workflow to automate bench.sh after deployment | Developer | 2 hours |
| F11 | Add egress cost estimate to bench.sh output | Developer | 30 min |

### Deferred — Revisit Next Iteration

**F11 (Data transfer modeling):** At demo scale (~1 KB JSON response), internet egress is <$0.01 per 1M invocations. Not worth modeling effort until the workload becomes a production API with meaningful response sizes.

## Next Steps

The team should start these this week:

1. **Add `ReservedConcurrentExecutions: 10`** to `ComputeDemoFunction` in `template.yaml` and run `sam deploy`. This caps unlimited cost exposure from the public Function URL in one line of IaC.
2. **Add AWS Budgets and Cost Anomaly Detection** as CloudFormation resources in `template.yaml` with a $5/month alert threshold and $1 anomaly impact threshold.
3. **Document a SMART target** in the README Before section: define the target cost per 1M invocations and the latency constraint the rightsizing cannot breach.
4. **Run multi-configuration benchmarks** at 256 MB and 512 MB using the existing bench.sh script, then switch to `Architectures: arm64` and repeat — the optimal memory/architecture combination is the core deliverable of this project.
5. **Add resource tags** (Environment, Project, ExpiresAfter) to `ComputeDemoFunction` and add a `AWS::Logs::LogGroup` with `RetentionInDays: 30` — both are single-block IaC additions that complete the tagging and lifecycle management baseline.
