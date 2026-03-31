# Snowsight Quick Start — Domain Classification Prompts
## Ski Co. Enterprise Data Enablement
### For Aaron Strey's Team — Zero Installation Required

---

> **Who this is for:** Anyone with Cortex Code access in Snowsight Workspaces.
> No CLI install, no configuration. Open a Workspace in Snowsight and paste these prompts.
>
> **Before you start:** Make sure `00_setup.sql` and `01_taxonomy.sql` have been
> run in your account. These are one-time setup steps.

---

## Prompt 0 — Verify Setup (Run First)

Paste this into CoCo in Snowsight to confirm everything is ready:

```
Check if DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY exists and has rows.
Also verify DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING exists.
Show me a quick count of domains in the taxonomy table.
Do not query any actual business data — metadata only.
```

**Expected response:** CoCo should confirm both tables exist and return 10 domain rows.

If setup isn't done yet, run `00_setup.sql` then `01_taxonomy.sql` in a Snowsight
SQL worksheet first.

---

## Prompt 1 — Catalog Inventory (See What You Have)

Use this prompt to get a full count of tables and columns across a specific database.
Replace `YOUR_DATABASE_NAME` with the actual database you want to scan.

```
Query INFORMATION_SCHEMA in the database called YOUR_DATABASE_NAME.
Give me a count of tables and columns per schema.
Show the results as a table sorted by schema name.
Do not query any actual table data — only use INFORMATION_SCHEMA.TABLES and
INFORMATION_SCHEMA.COLUMNS. Exclude the INFORMATION_SCHEMA schema itself.
```

**Tip:** Run this prompt once per database to understand the scope before classifying.

---

## Prompt 2 — Domain Classification (Single Database)

This is the main classification prompt. Replace `YOUR_DATABASE_NAME` with your target.
CoCo will analyze table and column names and suggest a domain from the taxonomy.

```
I need to classify every table in the database YOUR_DATABASE_NAME by data domain.

Step 1: Load the domain taxonomy from DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY.
Step 2: Query INFORMATION_SCHEMA.TABLES and INFORMATION_SCHEMA.COLUMNS in YOUR_DATABASE_NAME
        to get all table and column names. Exclude INFORMATION_SCHEMA schema.
Step 3: For each table, assign one of the 10 domains from the taxonomy based on the
        table name and column name patterns. Score confidence as HIGH, MEDIUM, or LOW.
        HIGH = strong keyword match. MEDIUM = partial match. LOW = best guess.
Step 4: Generate INSERT statements for DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING
        with these columns:
        DATABASE_NAME, SCHEMA_NAME, TABLE_NAME, COLUMN_NAME (use NULL for table-level),
        SUGGESTED_DOMAIN, SECONDARY_DOMAIN_SUGGESTION, CONFIDENCE_SCORE,
        CLASSIFICATION_RATIONALE, REVIEW_STATUS (= 'PENDING'), TAGGED_IND (= FALSE).

Show me a summary by domain and confidence BEFORE inserting.
Wait for my approval before running the INSERT.
Do not query actual table data — metadata only.
```

---

## Prompt 3 — Check the Review Queue

After classifications are inserted, use this to see what needs human review:

```
Query DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING and show me:
1. Count of rows by REVIEW_STATUS (PENDING, APPROVED, REJECTED)
2. Count of PENDING rows by SUGGESTED_DOMAIN
3. The 20 lowest-confidence PENDING rows (CONFIDENCE_SCORE = 'LOW') with their
   TABLE_NAME, SUGGESTED_DOMAIN, and CLASSIFICATION_RATIONALE

This will help me prioritize what to review first.
```

---

## Prompt 4 — Approve Classifications (Bulk)

After reviewing, use this to bulk-approve a domain's classifications:

```
I've reviewed the CLAIMS domain classifications and they look correct.
Generate an UPDATE statement to set REVIEW_STATUS = 'APPROVED' and
REVIEWED_BY = CURRENT_USER() and REVIEWED_AT = CURRENT_TIMESTAMP()
for all PENDING rows in DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING
where SUGGESTED_DOMAIN = 'CLAIMS'.

Show me the UPDATE statement before executing. Include a row count of
how many rows will be updated.
```

**Repeat for each domain after you've reviewed it.**

---

## Prompt 5 — Override a Classification

When CoCo guessed wrong and you want to correct it:

```
In DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING, the table called
YOUR_SCHEMA.YOUR_TABLE_NAME was classified as CLAIMS but it should be FINANCE.

Generate an UPDATE statement to:
- Set OVERRIDE_DOMAIN = 'FINANCE'
- Set REVIEW_STATUS = 'APPROVED'
- Set REVIEWED_BY = CURRENT_USER()
- Set REVIEWED_AT = CURRENT_TIMESTAMP()
- Set REVIEW_NOTES = 'Corrected from CLAIMS — this is a premium payment table'
Where TABLE_NAME = 'YOUR_TABLE_NAME' AND SCHEMA_NAME = 'YOUR_SCHEMA_NAME'.

Show me the UPDATE before executing.
```

---

## Prompt 6 — Apply Native Snowflake Tags

After approvals, use this to generate the TAG application statements:

```
I'm ready to apply native Snowflake tags to all approved classifications.

Query DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING where
REVIEW_STATUS = 'APPROVED' and TAGGED_IND = FALSE.

For each row, generate an ALTER TABLE statement to apply the tag:
  ALTER TABLE DATABASE_NAME.SCHEMA_NAME.TABLE_NAME
    SET TAG DOMAIN_CATALOG.GOVERNANCE.DOMAIN_TAG = 'DOMAIN_VALUE';

Use COALESCE(OVERRIDE_DOMAIN, SUGGESTED_DOMAIN) as the domain value.
Group statements by database so I can run them one database at a time.

Show me all generated statements before executing anything.
Do NOT execute automatically — I will review and run each block.
```

---

## Prompt 7 — Progress Dashboard

After tags are applied, check the running count:

```
Query DOMAIN_CATALOG.REVIEW.VW_DOMAIN_PROGRESS and show me the current
status of domain tagging across all 10 domains.

Format the output as a table with these columns:
Domain Name | Tables Classified | Tables Approved | Tables Tagged | Tagging %

Also query VW_OVERALL_PROGRESS for a single-row summary.
```

**This is the "running count" Aaron requested.** Pin this query to a Snowsight
dashboard tile for ongoing visibility.

---

## Prompt 8 — Multi-Database Scan (Advanced)

To classify multiple databases in one session:

```
I need to classify tables across multiple databases. Please process them one
at a time in this order:
1. DATABASE_ONE
2. DATABASE_TWO
3. DATABASE_THREE

For each database:
- Load the taxonomy from DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY
- Scan INFORMATION_SCHEMA.TABLES and INFORMATION_SCHEMA.COLUMNS
- Skip any schema named INFORMATION_SCHEMA or PUBLIC (unless it has business tables)
- Classify all tables against the taxonomy
- Show me the summary for that database and ask for approval before inserting
- After I approve, INSERT to DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING
- Then move to the next database

Remember: do not query actual table data, only metadata.
Let's start with DATABASE_ONE.
```

---

## Quick Reference — Domain IDs

| Use This ID | For This Data |
|-------------|--------------|
| `CLAIMS` | Claims, adjudication, service lines, remittance |
| `MEMBERS` | Members, enrollment, eligibility, demographics |
| `PROVIDERS` | Providers, NPI, network, directory |
| `CLINICAL` | Diagnoses, ICD codes, HEDIS, risk scores |
| `PHARMACY` | Rx claims, NDC codes, formulary, drug data |
| `FINANCE` | Premiums, capitation, MLR, budgets |
| `OPERATIONS` | Auth, appeals, grievances, call center |
| `REFERENCE` | Lookup tables, code tables, geography |
| `GOVERNANCE` | Audit logs, data quality, consent, HIPAA |
| `ANALYTICS` | KPIs, metrics, aggregates, data marts |

---

## Tips for Best Results

1. **Start with one database** — Don't try to classify all databases in one Snowsight session.
   Context limits are real. One database = one session.

2. **Prioritize LOW confidence rows** — CoCo flags its own uncertainty. Review those first.

3. **Use CLASSIFICATION_RATIONALE** — CoCo explains its reasoning. If the rationale sounds wrong,
   override the domain.

4. **Graduate to CLI for automation** — Once you've validated the workflow on one database,
   the CLI + `domain-classifier` skill handles bulk runs much more efficiently.

5. **The taxonomy is yours to modify** — Don't like the domain names? Update
   `DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY` and re-run classification. CoCo reads the live table.
