---
title: "CoCo Data Domain Classification Strategy"
project: "Ski Co. — Cortex Code Domain Tagging Workflow"
status: in_progress
current_phase: 1
total_phases: 6
session_count: 1
created: 2026-03-31
last_resumed: 2026-03-31
author: "Braedon Hill, Sr. Solution Engineer — Snowflake"
---

# CoCo Data Domain Classification Strategy
### Ski Co. Enterprise Data Enablement

> **Responding to:** Aaron Strey (VP, Enterprise Data Enablement) and Madhuri Avadhanam (Sr. Manager IT, Enterprise Data Management) request to use Cortex Code to classify Snowflake data by domain, produce table/field counts per domain, and maintain a running progress tracker as tagging matures.

---

## Objective

Use Snowflake's Cortex Code (CoCo) to:
1. Catalog every table and column across all Snowflake databases/schemas
2. Apply AI-powered data domain classification against a healthcare payer taxonomy
3. Write results to a human-reviewable staging table
4. Apply native Snowflake Tags after human approval
5. Surface a live progress dashboard showing tagging completeness by domain

---

## Success Criteria

- [ ] Healthcare payer domain taxonomy is defined and seeded into Snowflake reference table
- [ ] Native Snowflake TAG objects exist for each domain
- [ ] `DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING` table is operational
- [ ] CoCo can scan INFORMATION_SCHEMA and produce domain suggestions for any database
- [ ] Human review workflow is documented and functional
- [ ] Native tags are applied to reviewed + approved rows
- [ ] `VW_DOMAIN_PROGRESS` view returns live table/column counts per domain
- [ ] Snowsight quickstart prompts are validated and ready to hand to Ski Co.'s team
- [ ] CLI AGENTS.md + domain-classifier skill are ready to drop into any engineer's project folder

---

## Deliverables Index

| Artifact | Path | Purpose |
|----------|------|---------|
| AGENTS.md | `CoCo Domain Classification/AGENTS.md` | Project bootstrap for CLI users |
| domain-classifier skill | `CoCo Domain Classification/skills/domain-classifier.md` | Reusable CoCo skill |
| SQL Setup | `CoCo Domain Classification/sql/00_setup.sql` | TAG objects, DB, schema, tables |
| Taxonomy Seed | `CoCo Domain Classification/sql/01_taxonomy.sql` | Healthcare payer domain reference |
| Progress View | `CoCo Domain Classification/sql/02_progress_view.sql` | Live domain progress dashboard |
| Snowsight Prompts | `CoCo Domain Classification/prompts/snowsight_quickstart.md` | Zero-install quick start |

---

## Healthcare Payer Domain Taxonomy (Proposed Starter)

> This taxonomy is a proposed starting point. Ski Co. should review and adjust domain names, add sub-domains, or merge domains to match their existing data governance vocabulary.

| Domain ID | Domain Name | Description | Example Tables/Columns |
|-----------|------------|-------------|------------------------|
| `CLAIMS` | Claims | Medical, dental, vision, and behavioral health claims. Adjudication, payments, service lines. | CLAIM_ID, CLAIM_LINE, PROC_CODE, AMOUNT_PAID |
| `MEMBERS` | Members & Enrollment | Member demographics, enrollment, eligibility, plan assignment, group data. | MEMBER_ID, BIRTH_DT, ENROLL_START_DT, PLAN_TYPE |
| `PROVIDERS` | Providers | Provider directory, credentialing, network status, NPI, specialty, group affiliations. | NPI, PROVIDER_NAME, SPECIALTY, NETWORK_STATUS |
| `CLINICAL` | Clinical | Diagnoses, procedures, risk scores, care gaps, HEDIS measures, chronic conditions. | DX_CODE, ICD_CODE, RAF_SCORE, HEDIS_MEASURE |
| `PHARMACY` | Pharmacy | Prescription drug claims, formulary, NDC codes, pharmacy network. | NDC_CODE, DRUG_NAME, DAYS_SUPPLY, FORMULARY_TIER |
| `FINANCE` | Finance | Premiums, capitation, MLR, reserves, accounts payable/receivable, budgets. | PREMIUM_AMT, CAPITATION_AMT, MLR_RATIO |
| `OPERATIONS` | Operations | Call center, appeals, grievances, authorizations, care management workflows. | AUTH_ID, GRIEVANCE_ID, CASE_STATUS, CALL_DURATION |
| `REFERENCE` | Reference & Lookup | Code tables, geography, plan types, ICD/CPT code dictionaries, taxonomy tables. | STATE_CODE, ZIP_CODE, PLAN_TYPE_CD, ICD_DESC |
| `GOVERNANCE` | Governance & Audit | Data quality, audit logs, data lineage, access history, consent, HIPAA tracking. | AUDIT_TS, MASKED_IND, CONSENT_STATUS, DATA_OWNER |
| `ANALYTICS` | Analytics & Reporting | Derived metrics, aggregates, KPIs, dashboards, data mart outputs. | TOTAL_SPEND, PMPM_COST, MEMBER_MONTHS |

---

## Architecture Overview

```
┌─────────────────────────────────────────────────────────────┐
│                    CLASSIFICATION WORKFLOW                    │
├─────────────────────────────────────────────────────────────┤
│                                                               │
│  INFORMATION_SCHEMA          CoCo (AI Classification)         │
│  (All databases)      ──►    - Table name analysis            │
│  - TABLES                    - Column name pattern matching   │
│  - COLUMNS                   - AI_CLASSIFY against taxonomy   │
│                       ──►    - Confidence scoring             │
│                                         │                     │
│                                         ▼                     │
│                         DOMAIN_CATALOG.REVIEW                 │
│                         CLASSIFICATION_STAGING                │
│                         (Human review queue)                  │
│                                         │                     │
│                              Human review in Snowsight        │
│                              UPDATE STATUS = 'APPROVED'       │
│                                         │                     │
│                                         ▼                     │
│                         ALTER TABLE SET TAG DOMAIN = '...'    │
│                         (Native Snowflake Tags applied)       │
│                                         │                     │
│                                         ▼                     │
│                         VW_DOMAIN_PROGRESS                    │
│                         (Live counts by domain)               │
└─────────────────────────────────────────────────────────────┘
```

---

## CoCo Surface Strategy

### Path A — Snowsight (Start Here, Zero Setup)

**Who:** Madhuri's team today, no installation required.
**When:** First pass classification, quick wins, leadership demos.
**What CoCo can do from Snowsight:**
- Query INFORMATION_SCHEMA to inventory all tables/columns
- Generate domain classification suggestions (as INSERT statements)
- Produce the progress count query on demand

**Limitation:** No AGENTS.md, no persistent skills, no automated multi-step execution. Each prompt is manual.

### Path B — CLI (Graduate Here for Automation)

**Who:** Data engineers who want repeatable, automated classification runs.
**When:** After initial setup is validated; for ongoing classification as new tables are added.
**What CoCo can do from CLI:**
- Load the `domain-classifier` skill automatically
- Run discovery → classify → stage → report as a single command
- Apply tags post-review with one prompt
- Maintain context across sessions via AGENTS.md

---

## Phase Plan

### Phase 1 — Foundation Setup
**STATUS: READY**

- [ ] Run `sql/00_setup.sql` in Ski Co.'s Snowflake account
  - Creates `DOMAIN_CATALOG` database
  - Creates `DOMAIN_CATALOG.REFERENCE` schema (taxonomy table)
  - Creates `DOMAIN_CATALOG.REVIEW` schema (staging + approved tables)
  - Creates all 10 Snowflake TAG objects (`DOMAIN_TAG` with allowed values)
- [ ] Run `sql/01_taxonomy.sql`
  - Seeds the 10-domain healthcare payer taxonomy into `DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY`
- [ ] Verify TAG objects exist: `SHOW TAGS IN ACCOUNT`
- [ ] Verify taxonomy rows: `SELECT * FROM DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY`

### Phase 2 — CoCo Configuration (CLI Users)
**STATUS: BLOCKED ON PHASE 1**

- [ ] Copy `CoCo Domain Classification/` folder to engineer's local machine
- [ ] Place `AGENTS.md` at project root (e.g., `~/projects/ski-co-domain-tagging/AGENTS.md`)
- [ ] Copy `skills/domain-classifier.md` to `~/.snowflake/cortex/skills/`
- [ ] Connect CoCo CLI to Ski Co.'s Snowflake account (`cortex connections set <connection>`)
- [ ] Start session: `cortex` from project root — verify AGENTS.md loads cleanly
- [ ] Invoke skill test: `$domain-classifier` — verify skill loads

### Phase 3 — Snowsight Quick Start (No Install)
**STATUS: BLOCKED ON PHASE 1**

- [ ] Open Cortex Code in Snowsight Workspaces
- [ ] Paste Prompt 1 from `prompts/snowsight_quickstart.md`: catalog inventory
- [ ] Paste Prompt 2: domain classification with taxonomy
- [ ] Review CoCo's INSERT statements and run them
- [ ] Verify rows appear in `DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING`

### Phase 4 — CLI Full Discovery Run
**STATUS: BLOCKED ON PHASE 2**

- [ ] From CLI: `Scan all databases I have access to and classify every table and column against the domain taxonomy. Use the domain-classifier skill.`
- [ ] CoCo executes: SHOW DATABASES → INFORMATION_SCHEMA loop → AI classification → batch INSERT to staging
- [ ] Verify row counts in staging table match expected table/column inventory
- [ ] Review CoCo's confidence scores — flag any LOW confidence rows for manual review

### Phase 5 — Human Review + Tag Application
**STATUS: BLOCKED ON PHASE 4**

- [ ] Open Snowsight SQL worksheet or Workspaces notebook
- [ ] Run: `SELECT * FROM DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING WHERE REVIEW_STATUS = 'PENDING' ORDER BY CONFIDENCE_SCORE ASC`
- [ ] Review low-confidence rows first; update SUGGESTED_DOMAIN where needed
- [ ] Update status: `UPDATE CLASSIFICATION_STAGING SET REVIEW_STATUS = 'APPROVED', REVIEWED_BY = CURRENT_USER() WHERE ...`
- [ ] Apply tags via CoCo CLI: `Generate and run ALTER TABLE statements to apply DOMAIN_TAG for all APPROVED rows in the staging table`
- [ ] Verify: `SELECT * FROM TABLE(INFORMATION_SCHEMA.TAG_REFERENCES_ALL_COLUMNS('DB.SCHEMA.TABLE', 'table')) WHERE TAG_NAME = 'DOMAIN_TAG'`

### Phase 6 — Progress Dashboard
**STATUS: BLOCKED ON PHASE 5**

- [ ] Run `sql/02_progress_view.sql` to create `VW_DOMAIN_PROGRESS`
- [ ] Validate view returns correct domain counts
- [ ] Pin the view query to a Snowsight dashboard tile
- [ ] Confirm running count updates as more tags are applied
- [ ] Share Snowsight dashboard link with Aaron Strey's team for ongoing visibility

---

## Key Design Decisions

| Decision | Choice | Rationale |
|----------|--------|-----------|
| Tagging mechanism | Both table + native TAG | Table enables review; TAG enables governance and programmatic queries |
| Classification engine | CoCo LLM inference + AI_CLASSIFY fallback | CoCo understands naming patterns; AI_CLASSIFY handles ambiguous columns at scale |
| Human review gate | Required before tag application | Healthcare data — no fully automated tagging on production objects without human sign-off |
| Confidence scoring | 3-tier: HIGH / MEDIUM / LOW | Engineers can prioritize their review queue efficiently |
| Taxonomy scope | 10 domains, extensible | Covers all major payer data domains; new domains can be added to the reference table |

---

## Constraints & Risks

| Risk | Mitigation |
|------|-----------|
| CoCo cannot access Ski Co.'s env from SE laptop | All artifacts are designed to be self-contained and runnable by Ski Co.'s own engineers |
| INFORMATION_SCHEMA access may be restricted by RBAC | SQL scripts use SHOW DATABASES to work within granted permissions; engineers run with their own role |
| Taxonomy may not match Ski Co.'s actual vocabulary | Taxonomy is seeded as a reference table — engineers can INSERT/UPDATE/DELETE domains before running classification |
| High column volume may hit context limits | CLI skill batches by schema (not full account at once); Snowsight users classify one database at a time |
| PHI in column names | AGENTS.md enforces: never display sample data, only metadata (column names, table names, counts) |

---

## Session Log

- 2026-03-31: Plan created. All 6 artifacts authored. Ready for handoff to Ski Co. team.
