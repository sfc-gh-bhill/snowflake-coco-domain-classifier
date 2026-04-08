# snowflake-coco-domain-classifier

A plug-and-play toolkit for using **Snowflake's Cortex Code (CoCo)** to automatically classify your Snowflake data catalog by enterprise data domain — with a built-in human review gate and native Snowflake Tag application.

Built for healthcare payer environments but applicable to any Snowflake account.

---

## What This Does

1. **Discovers** — Scans `INFORMATION_SCHEMA` across all target databases (metadata only, no data values)
2. **Classifies** — CoCo infers data domains from table/column naming patterns against a configurable taxonomy
3. **Stages** — All suggestions land in a human-reviewable table as `PENDING` — nothing touches production objects yet
4. **Reviews** — Team approves, overrides, or rejects suggestions in Snowsight
5. **Tags** — CoCo applies native Snowflake `TAG` objects to approved classifications
6. **Tracks** — Live progress views show tagging completeness by domain, updated in real time

---

## Repository Structure

```
snowflake-coco-domain-classifier/
├── AGENTS.md                          # CoCo CLI project bootstrap
├── README.md
├── docs/
│   └── CoCo_Domain_Classification_Strategy.html  # Strategy document (open in browser)
├── plans/
│   └── PLAN_coco_domain_classification_2026-03-31.md  # Full 6-phase implementation plan
├── prompts/
│   └── snowsight_quickstart.md        # 8 ready-to-paste Snowsight prompts (zero install)
├── skills/
│   └── domain-classifier.md           # CoCo custom skill for CLI users
└── sql/
    ├── 00_setup.sql                   # One-time setup: DB, schemas, tables, TAG objects
    ├── 01_taxonomy.sql                # Seeds the 10-domain healthcare payer taxonomy
    └── 02_progress_view.sql           # Live domain progress views
```

---

## Quick Start — Snowsight (Zero Install)

1. **Run setup** (needs SYSADMIN): execute `sql/00_setup.sql` then `sql/01_taxonomy.sql` in your account
2. **Review the taxonomy** in `sql/01_taxonomy.sql` — adjust domain names to match your vocabulary
3. **Open Cortex Code in Snowsight** (no install required — GA as of March 2026, currently free)
4. **Paste the prompts** from `prompts/snowsight_quickstart.md` — start with Prompt 0 to verify setup
5. **Classify one database** using Prompt 2 — review results in the staging table
6. **Check progress** with `SELECT * FROM DOMAIN_CATALOG.REVIEW.VW_DOMAIN_PROGRESS`

---

## Full Automation — CoCo CLI

```bash
# Install CoCo CLI
curl -LsS https://ai.snowflake.com/static/cc-scripts/install.sh | sh

# Copy skill to CoCo skills directory
cp skills/domain-classifier.md ~/.snowflake/cortex/skills/

# Start a session from this project root (AGENTS.md is picked up automatically)
cortex

# Run the full classification workflow
$domain-classifier
```

---

## Domain Taxonomy

The default taxonomy covers 10 healthcare payer domains:

| Domain | Covers |
|--------|--------|
| `CLAIMS` | Claims, adjudication, service lines, remittance |
| `MEMBERS` | Members, enrollment, eligibility, demographics |
| `PROVIDERS` | Providers, NPI, network, credentialing |
| `CLINICAL` | Diagnoses, ICD/CPT, HEDIS, risk scores |
| `PHARMACY` | Rx claims, NDC, formulary, drug data |
| `FINANCE` | Premiums, capitation, MLR, budgets |
| `OPERATIONS` | Auth, appeals, grievances, call center |
| `REFERENCE` | Lookup tables, code tables, geography |
| `GOVERNANCE` | Audit logs, data quality, consent, HIPAA |
| `ANALYTICS` | KPIs, metrics, aggregates, data marts |

**Taxonomy is fully configurable.** It lives in `DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY` — a plain Snowflake table you can INSERT/UPDATE/DELETE before the first run. Sub-domains are supported.

---

## Key Snowflake Objects Created

| Object | Type | Purpose |
|--------|------|---------|
| `DOMAIN_CATALOG` | Database | All classification objects |
| `DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY` | Table | Editable domain taxonomy |
| `DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING` | Table | Human review queue |
| `DOMAIN_CATALOG.REVIEW.CLASSIFICATION_APPROVED` | Table | Post-review archive |
| `DOMAIN_CATALOG.GOVERNANCE.DOMAIN_TAG` | Tag | Native Snowflake tag applied to tables/columns |
| `DOMAIN_CATALOG.REVIEW.VW_DOMAIN_PROGRESS` | View | Live counts by domain |
| `DOMAIN_CATALOG.REVIEW.VW_OVERALL_PROGRESS` | View | Single-row account summary |
| `DOMAIN_CATALOG.REVIEW.VW_REVIEW_QUEUE` | View | Pending items, lowest confidence first |

---

## PHI / Security Notes

- CoCo **never queries actual table data** — only `INFORMATION_SCHEMA` metadata (table names, column names, counts)
- The `AGENTS.md` enforces this as a hard rule in every CLI session
- All tag applications require explicit human approval before execution (`PLAN_ACT` mode)
- Compatible with Snowflake RBAC — CoCo operates within the permissions of the connected role

---

## Prerequisites

- Snowflake account with Cortex Code enabled
- Role with `SYSADMIN` (or equivalent `CREATE DATABASE` / `CREATE TAG` privileges) to run `00_setup.sql`
- Cortex Code in Snowsight (free, GA) **or** CoCo CLI (token-based, GA)

---

## Author

Braedon Hill — Sr. Solution Engineer, Snowflake  
March 2026


---

## Disclaimer

This project was created by Braedon Hill as a personal/educational/demonstration exercise.
It is **not** official Snowflake documentation or software and is **not** reviewed,
endorsed, or supported by Snowflake Inc.

Provided "AS IS" — see [DISCLAIMER.md](./DISCLAIMER.md) for full details.

![License](https://img.shields.io/badge/License-Apache%202.0-blue.svg)
