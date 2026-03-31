---
name: domain-classifier
description: >
  Classifies Snowflake tables and columns by healthcare payer data domain.
  Reads INFORMATION_SCHEMA, applies AI-powered domain inference against the
  taxonomy in DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY, and writes results
  to the human-review staging table. Supports single-database or full-account
  scans. Never queries actual data — metadata only.
triggers:
  - domain-classifier
  - classify data domains
  - classify tables
  - classify columns
  - domain tagging
  - tag by domain
version: "1.0"
author: "Braedon Hill, Snowflake SE"
---

# Domain Classifier Skill

## Purpose

This skill orchestrates the full domain classification workflow:

1. **Discover** — Query INFORMATION_SCHEMA to inventory tables and columns
2. **Classify** — Apply domain inference against the taxonomy
3. **Stage** — Write suggestions to the review table with confidence scores
4. **Report** — Output a summary of what was classified and confidence breakdown

---

## Step 1: Confirm Scope

Before doing anything, ask the user:

> "Which databases should I scan? Options:
> - A specific database (e.g., `CLAIMS_DB`)
> - A list of databases
> - All databases I have access to (runs SHOW DATABASES first)
>
> Note: For large environments (>10,000 columns), I recommend scanning one
> database at a time to stay within context limits."

Wait for the user's answer before proceeding.

---

## Step 2: Load the Taxonomy

Execute this query and hold the results in memory for the classification step:

```sql
SELECT
    DOMAIN_ID,
    DOMAIN_NAME,
    DOMAIN_DESCRIPTION,
    EXAMPLE_KEYWORDS
FROM DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY
ORDER BY DOMAIN_ID;
```

If this fails (table doesn't exist), stop and tell the user:
> "The taxonomy table doesn't exist yet. Please run `sql/00_setup.sql` and
> `sql/01_taxonomy.sql` first, then retry."

---

## Step 3: Inventory Tables and Columns

For each database in scope, run:

```sql
SELECT
    t.TABLE_CATALOG,
    t.TABLE_SCHEMA,
    t.TABLE_NAME,
    t.TABLE_TYPE,
    t.ROW_COUNT,
    c.COLUMN_NAME,
    c.DATA_TYPE,
    c.ORDINAL_POSITION
FROM <DATABASE>.INFORMATION_SCHEMA.TABLES t
INNER JOIN <DATABASE>.INFORMATION_SCHEMA.COLUMNS c
    ON  t.TABLE_CATALOG = c.TABLE_CATALOG
    AND t.TABLE_SCHEMA  = c.TABLE_SCHEMA
    AND t.TABLE_NAME    = c.TABLE_NAME
WHERE t.TABLE_SCHEMA NOT IN ('INFORMATION_SCHEMA')
    AND t.TABLE_TYPE IN ('BASE TABLE', 'VIEW')
ORDER BY t.TABLE_SCHEMA, t.TABLE_NAME, c.ORDINAL_POSITION;
```

Replace `<DATABASE>` with the actual database name for each database in scope.

**Output a count to the user:**
> "Found [N] tables and [M] columns across [K] schemas in [DATABASE_NAME]."

---

## Step 4: Domain Classification

For each TABLE (not each column individually — classify at the table level first,
then apply to all columns in that table), apply this classification logic:

### Classification Algorithm

**Primary signal — Table name pattern matching against taxonomy keywords:**

| Domain | Strong Keywords |
|--------|----------------|
| CLAIMS | claim, adjudic, remit, eob, paid, billed, allowed, service_line, proc_code, cpt |
| MEMBERS | member, enroll, eligib, subscriber, dependent, beneficiar, demograph, group |
| PROVIDERS | provider, npi, physician, facility, network, credent, specialty, directory |
| CLINICAL | dx, diag, icd, cpt, hedis, risk, chronic, condition, encounter, clinical, raf |
| PHARMACY | pharm, drug, rx, ndc, formulary, prescription, dispens, days_supply |
| FINANCE | premium, capitat, mlr, reserve, revenue, budget, payment, financial, remit |
| OPERATIONS | appeal, grievanc, auth, prior_auth, call, case, care_mgmt, workflow, queue |
| REFERENCE | ref_, lkp_, lookup, code, taxonomy, zip, state, type_cd, icd_desc, cpt_desc |
| GOVERNANCE | audit, lineage, consent, mask, phi, hipaa, access_log, quality, dq_ |
| ANALYTICS | metric, kpi, report, dashboard, summary, agg_, total_, pmpm, trend, mart |

**Confidence scoring:**
- **HIGH** — 2+ strong keyword matches in table name or dominant column names
- **MEDIUM** — 1 strong keyword match, or matches in column names but not table name
- **LOW** — No clear match; best-guess based on overall column pattern

**Fallback:** If a table has columns matching multiple domains, assign the domain
with the most column-level keyword hits. Record the runner-up domain in
`SECONDARY_DOMAIN_SUGGESTION`.

---

## Step 5: Build INSERT Batch

Present the user with a summary BEFORE executing:

> "I'm ready to insert [N] classification rows into the staging table.
> Here's the breakdown:
> - CLAIMS: [n] tables
> - MEMBERS: [n] tables
> - [etc.]
> - HIGH confidence: [n] | MEDIUM: [n] | LOW: [n]
>
> Shall I proceed with the INSERT?"

Wait for approval, then execute:

```sql
INSERT INTO DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING (
    DATABASE_NAME,
    SCHEMA_NAME,
    TABLE_NAME,
    COLUMN_NAME,
    SUGGESTED_DOMAIN,
    SECONDARY_DOMAIN_SUGGESTION,
    CONFIDENCE_SCORE,
    CLASSIFICATION_RATIONALE,
    REVIEW_STATUS,
    CLASSIFIED_BY,
    CLASSIFIED_AT,
    TAGGED_IND
)
VALUES
-- (batch of values generated by the classification above)
;
```

Use batch VALUES inserts — do not execute one INSERT per row.
Use `CURRENT_USER()` for CLASSIFIED_BY and `CURRENT_TIMESTAMP()` for CLASSIFIED_AT.
Set REVIEW_STATUS = 'PENDING' for all new rows.
Set TAGGED_IND = FALSE for all new rows.

---

## Step 6: Report

After the INSERT completes, run this summary query and present results:

```sql
SELECT
    SUGGESTED_DOMAIN,
    CONFIDENCE_SCORE,
    COUNT(DISTINCT TABLE_NAME) AS TABLE_COUNT,
    COUNT(COLUMN_NAME)         AS COLUMN_COUNT
FROM DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING
WHERE CLASSIFIED_AT >= CURRENT_TIMESTAMP() - INTERVAL '1 hour'
GROUP BY SUGGESTED_DOMAIN, CONFIDENCE_SCORE
ORDER BY SUGGESTED_DOMAIN, CONFIDENCE_SCORE;
```

Then tell the user:

> "Classification complete. Here's your next step:
>
> 1. **Review** — Query the staging table, prioritize LOW confidence rows:
>    `SELECT * FROM DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING WHERE REVIEW_STATUS = 'PENDING' ORDER BY CONFIDENCE_SCORE ASC`
>
> 2. **Approve** — Update STATUS to 'APPROVED' for correct classifications
>
> 3. **Apply tags** — Tell me: 'Apply DOMAIN_TAG for all approved rows'
>    and I'll generate the ALTER TABLE statements."

---

## Edge Cases

- **Table already classified:** Before inserting, check for existing rows in
  staging with the same DATABASE_NAME + SCHEMA_NAME + TABLE_NAME. Skip duplicates
  and tell the user how many were skipped.

- **INFORMATION_SCHEMA access denied:** Catch the error, skip that database,
  log it in the report as "ACCESS DENIED — skipped", continue with others.

- **Zero tables found:** Tell the user the schema may be empty or access may be
  restricted.

- **>500 tables in a single run:** Warn the user and offer to classify schema by
  schema instead of all at once.
