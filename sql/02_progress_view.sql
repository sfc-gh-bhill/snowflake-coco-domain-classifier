-- SPDX-License-Identifier: Apache-2.0
-- Copyright 2026 Braedon Hill

-- ============================================================
-- CoCo Domain Classification — Progress View
-- Ski Co. Enterprise Data Enablement
-- Author: Braedon Hill, Snowflake SE
-- Date: 2026-03-31
--
-- PURPOSE:
--   Creates VW_DOMAIN_PROGRESS — the live running count view
--   Aaron Strey requested. Shows tables and columns classified,
--   reviewed, and tagged per domain. Refreshes on every query.
--
-- PREREQUISITES:
--   00_setup.sql and 01_taxonomy.sql must be run first.
--   At least one classification run must have been completed.
-- ============================================================

CREATE OR REPLACE VIEW DOMAIN_CATALOG.REVIEW.VW_DOMAIN_PROGRESS
COMMENT = 'Live domain classification progress — tables and columns by status and domain'
AS
WITH taxonomy AS (
    SELECT
        DOMAIN_ID,
        DOMAIN_NAME
    FROM DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY
    WHERE ACTIVE_IND = TRUE
),

staging_summary AS (
    SELECT
        COALESCE(OVERRIDE_DOMAIN, SUGGESTED_DOMAIN) AS DOMAIN_ID,
        REVIEW_STATUS,
        TAGGED_IND,
        COUNT(DISTINCT TABLE_NAME)                   AS TABLE_COUNT,
        COUNT(COLUMN_NAME)                           AS COLUMN_COUNT
    FROM DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING
    GROUP BY
        COALESCE(OVERRIDE_DOMAIN, SUGGESTED_DOMAIN),
        REVIEW_STATUS,
        TAGGED_IND
)

SELECT
    t.DOMAIN_ID,
    t.DOMAIN_NAME,

    -- Total classified (all statuses)
    COALESCE(SUM(s.TABLE_COUNT),  0)  AS TABLES_CLASSIFIED,
    COALESCE(SUM(s.COLUMN_COUNT), 0)  AS COLUMNS_CLASSIFIED,

    -- Pending human review
    COALESCE(SUM(CASE WHEN s.REVIEW_STATUS = 'PENDING'   THEN s.TABLE_COUNT  ELSE 0 END), 0) AS TABLES_PENDING_REVIEW,
    COALESCE(SUM(CASE WHEN s.REVIEW_STATUS = 'PENDING'   THEN s.COLUMN_COUNT ELSE 0 END), 0) AS COLUMNS_PENDING_REVIEW,

    -- Approved by human reviewer
    COALESCE(SUM(CASE WHEN s.REVIEW_STATUS = 'APPROVED'  THEN s.TABLE_COUNT  ELSE 0 END), 0) AS TABLES_APPROVED,
    COALESCE(SUM(CASE WHEN s.REVIEW_STATUS = 'APPROVED'  THEN s.COLUMN_COUNT ELSE 0 END), 0) AS COLUMNS_APPROVED,

    -- Rejected (needs reclassification)
    COALESCE(SUM(CASE WHEN s.REVIEW_STATUS = 'REJECTED'  THEN s.TABLE_COUNT  ELSE 0 END), 0) AS TABLES_REJECTED,

    -- Tagged with native Snowflake TAG
    COALESCE(SUM(CASE WHEN s.TAGGED_IND = TRUE           THEN s.TABLE_COUNT  ELSE 0 END), 0) AS TABLES_TAGGED,
    COALESCE(SUM(CASE WHEN s.TAGGED_IND = TRUE           THEN s.COLUMN_COUNT ELSE 0 END), 0) AS COLUMNS_TAGGED,

    -- Progress percentage (tagged / classified)
    CASE
        WHEN COALESCE(SUM(s.TABLE_COUNT), 0) = 0 THEN 0
        ELSE ROUND(
            100.0 * COALESCE(SUM(CASE WHEN s.TAGGED_IND = TRUE THEN s.TABLE_COUNT ELSE 0 END), 0)
            / COALESCE(SUM(s.TABLE_COUNT), 1),
            1
        )
    END AS TABLE_TAGGING_PCT

FROM taxonomy t
LEFT JOIN staging_summary s
    ON t.DOMAIN_ID = s.DOMAIN_ID
GROUP BY
    t.DOMAIN_ID,
    t.DOMAIN_NAME
ORDER BY
    t.DOMAIN_ID;

-- ── Supplemental Queries ─────────────────────────────────────

-- 1. Overall account-level progress summary
CREATE OR REPLACE VIEW DOMAIN_CATALOG.REVIEW.VW_OVERALL_PROGRESS
COMMENT = 'Single-row account-level tagging progress summary'
AS
SELECT
    COUNT(DISTINCT TABLE_NAME)                                                    AS TOTAL_TABLES_CLASSIFIED,
    COUNT(DISTINCT CASE WHEN REVIEW_STATUS = 'APPROVED' THEN TABLE_NAME END)      AS TOTAL_TABLES_APPROVED,
    COUNT(DISTINCT CASE WHEN TAGGED_IND = TRUE           THEN TABLE_NAME END)      AS TOTAL_TABLES_TAGGED,
    COUNT(COLUMN_NAME)                                                             AS TOTAL_COLUMNS_CLASSIFIED,
    COUNT(CASE WHEN TAGGED_IND = TRUE THEN COLUMN_NAME END)                        AS TOTAL_COLUMNS_TAGGED,
    ROUND(
        100.0 * COUNT(DISTINCT CASE WHEN TAGGED_IND = TRUE THEN TABLE_NAME END)
        / NULLIF(COUNT(DISTINCT TABLE_NAME), 0),
        1
    )                                                                              AS OVERALL_TAGGING_PCT,
    MAX(CLASSIFIED_AT)                                                             AS LAST_CLASSIFICATION_RUN,
    MAX(TAGGED_AT)                                                                 AS LAST_TAG_APPLIED
FROM DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING;

-- 2. Review queue — pending items sorted by confidence (lowest first)
CREATE OR REPLACE VIEW DOMAIN_CATALOG.REVIEW.VW_REVIEW_QUEUE
COMMENT = 'Human review queue — PENDING rows, lowest confidence first'
AS
SELECT
    STAGING_ID,
    DATABASE_NAME,
    SCHEMA_NAME,
    TABLE_NAME,
    COLUMN_NAME,
    SUGGESTED_DOMAIN,
    SECONDARY_DOMAIN_SUGGESTION,
    CONFIDENCE_SCORE,
    CLASSIFICATION_RATIONALE,
    CLASSIFIED_BY,
    CLASSIFIED_AT,
    CASE CONFIDENCE_SCORE
        WHEN 'LOW'    THEN 1
        WHEN 'MEDIUM' THEN 2
        WHEN 'HIGH'   THEN 3
        ELSE 4
    END AS SORT_ORDER
FROM DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING
WHERE REVIEW_STATUS = 'PENDING'
ORDER BY SORT_ORDER, DATABASE_NAME, SCHEMA_NAME, TABLE_NAME;

-- ── Verification ─────────────────────────────────────────────
-- SELECT * FROM DOMAIN_CATALOG.REVIEW.VW_DOMAIN_PROGRESS;
-- SELECT * FROM DOMAIN_CATALOG.REVIEW.VW_OVERALL_PROGRESS;
-- SELECT * FROM DOMAIN_CATALOG.REVIEW.VW_REVIEW_QUEUE LIMIT 50;
