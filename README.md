# dbt Telecom Governance Pipeline

> End-to-end dbt project transforming raw Nokia OSS network events into governed, tested, and documented data marts for KPI reporting and SLA enforcement across four European markets.

**Stack:** dbt Core 1.11 · DuckDB · Python · SQL Server patterns  
**Tests:** 18/18 passing · **Models:** 6 · **Markets:** FI · DK · FR · ES  
**Demo:** [joaofdomingues.github.io/dbt-telecom-governance](https://joaofdomingues.github.io/dbt-telecom-governance)

---

## Overview

This project demonstrates production-grade data engineering practices using dbt: layered transformation architecture, inline data quality controls, schema documentation, and a composite SLA scorecard — applied to a telecom network KPI domain (throughput, latency, availability) across a multi-market European environment.

Built as a portfolio project to demonstrate fit for data engineering roles requiring dbt, Azure Databricks, data governance, and regulated-sector experience.

---

## Pipeline Architecture

```
Seeds (raw)          Staging (views)              Intermediate           Marts (tables)
─────────────        ───────────────              ────────────           ──────────────
raw_network_events → stg_network_events ──┐
                                          ├──► int_network_events ──► mart_network_kpi_hourly
raw_sites          → stg_sites          ──┘    _enriched           ──► mart_site_scorecard

                                                                    ──► dq_audit_report  (quality)
```

---

## Models

| Layer | Model | Materialization | Description |
|---|---|---|---|
| Staging | `stg_network_events` | view | Type casting, null detection, inline DQ flags |
| Staging | `stg_sites` | view | Site dimension with geometry and deployment metadata |
| Intermediate | `int_network_events_enriched` | view | VALID events joined with site metadata + performance tier |
| Mart | `mart_network_kpi_hourly` | table | Hourly KPI aggregates by market and technology |
| Mart | `mart_site_scorecard` | table | Per-site composite score (0–100), letter grade, SLA % |
| Quality | `dq_audit_report` | table | DQ gate status (PASS / WARNING / FAIL) per batch |

### Data Quality Classification

Each event in `stg_network_events` is assigned a `dq_status`:

| Status | Condition |
|---|---|
| `VALID` | All checks pass |
| `MISSING_DATA` | `throughput_mbps` is null |
| `INVALID_VALUE` | `throughput_mbps` < 0 |
| `DEGRADED` | `availability_pct` < 90% |
| `HIGH_ERROR_RATE` | `error_rate_pct` > 5% |

Only `VALID` records flow into the intermediate and mart layers.

### DQ Gate Thresholds (`dq_audit_report`)

| Gate | Threshold |
|---|---|
| `PASS` | ≥ 95% valid records |
| `WARNING` | ≥ 80% valid records |
| `FAIL` | < 80% valid records |

### Site Scorecard (`mart_site_scorecard`)

Composite score formula (0–100):

```
score = (avg_throughput / 1000) × 40
      + (1 − avg_latency / 50)  × 30
      + (avg_availability / 100) × 30
```

---

## Tests

18 tests defined in `models/schema.yml`, all passing:

```
dbt test

Done. PASS=18 WARN=0 ERROR=0 SKIP=0 TOTAL=18
```

Test types: `unique`, `not_null`, `accepted_values` across all layers.

---

## Getting Started

### Prerequisites

```bash
pip install dbt-duckdb
```

### Run

```bash
git clone https://github.com/joaofdomingues/dbt-telecom-governance.git
cd dbt-telecom-governance

# Configure profile
cp .dbt/profiles.yml.example ~/.dbt/profiles.yml

dbt seed       # Load raw CSV data
dbt run        # Build all models
dbt test       # Run 18 tests
dbt docs generate && dbt docs serve   # Browse lineage
```

### Profile (`~/.dbt/profiles.yml`)

```yaml
dbt_telecom_governance:
  target: dev
  outputs:
    dev:
      type: duckdb
      path: ./telecom_dw.duckdb
      threads: 4
```

---

## Project Structure

```
dbt_telecom_governance/
├── seeds/
│   ├── raw_network_events.csv   # Nokia OSS KPI export (20 events, 4 markets)
│   └── raw_sites.csv            # Site registry (12 sites, EMEA)
├── models/
│   ├── staging/
│   │   ├── stg_network_events.sql
│   │   └── stg_sites.sql
│   ├── intermediate/
│   │   └── int_network_events_enriched.sql
│   ├── marts/
│   │   ├── mart_network_kpi_hourly.sql
│   │   └── mart_site_scorecard.sql
│   ├── quality/
│   │   └── dq_audit_report.sql
│   └── schema.yml               # All column docs + tests
├── docs/
│   └── index.html               # Interactive demo page
└── dbt_project.yml
```

---

## Domain Context

KPI metrics mirror Nokia network performance data from multi-market European deployments (Finland, Denmark, France, Spain) — the same domain covered in professional experience across telecom analytics projects. Metrics include:

- **Throughput** (Mbps) — downlink per site per hour
- **Latency** (ms) — round-trip time
- **Availability** (%) — site uptime, SLA threshold at 99.9%
- **Error rate** (%) — packet/frame error ratio

---

## Related Portfolio Projects

| Project | Stack | Link |
|---|---|---|
| ETL Banking Risk Pipeline | Python · Spark · Delta Lake | [kcs-data-engineering-portfolio](https://github.com/joaofdomingues/kcs-data-engineering-portfolio) |
| Azure Databricks Credit Scoring | PySpark · Azure · MLflow | [kcs-data-engineering-portfolio](https://github.com/joaofdomingues/kcs-data-engineering-portfolio) |
| Insurance DWH (SQL Server) | SSIS · SSRS · Star Schema | [kcs-data-engineering-portfolio](https://github.com/joaofdomingues/kcs-data-engineering-portfolio) |

---

## Author

**João Domingues** — Data Engineer · Aveiro, Portugal  
[github.com/joaofdomingues](https://github.com/joaofdomingues)
