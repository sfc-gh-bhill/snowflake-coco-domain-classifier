-- SPDX-License-Identifier: Apache-2.0
-- Copyright 2026 Braedon Hill

-- ============================================================
-- CoCo Domain Classification — Setup Script
-- Ski Co. Enterprise Data Enablement
-- Author: Braedon Hill, Snowflake SE
-- Date: 2026-03-31
--
-- PURPOSE:
--   Creates all Snowflake objects required for the domain
--   classification workflow:
--     - DOMAIN_CATALOG database
--     - REFERENCE schema (taxonomy)
--     - REVIEW schema (staging + approved tables)
--     - GOVERNANCE schema (native TAG objects)
--
-- PREREQUISITES:
--   Run with a role that has SYSADMIN or equivalent privileges
--   to create databases, schemas, tables, and tags.
--
-- USAGE:
--   Execute in Snowsight SQL worksheet or via CLI:
--   snow sql -f sql/00_setup.sql
-- ============================================================

-- ── Database ────────────────────────────────────────────────
CREATE DATABASE IF NOT EXISTS DOMAIN_CATALOG
    COMMENT = 'Ski Co. data domain classification catalog';

-- ── Schemas ─────────────────────────────────────────────────
CREATE SCHEMA IF NOT EXISTS DOMAIN_CATALOG.REFERENCE
    COMMENT = 'Domain taxonomy reference data';

CREATE SCHEMA IF NOT EXISTS DOMAIN_CATALOG.REVIEW
    COMMENT = 'Human review staging and approved classifications';

CREATE SCHEMA IF NOT EXISTS DOMAIN_CATALOG.GOVERNANCE
    COMMENT = 'Native Snowflake Tag objects for domain classification';

-- ── Taxonomy Reference Table ─────────────────────────────────
CREATE TABLE IF NOT EXISTS DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY (
    DOMAIN_ID            VARCHAR(50)   NOT NULL,
    DOMAIN_NAME          VARCHAR(100)  NOT NULL,
    DOMAIN_DESCRIPTION   VARCHAR(500),
    EXAMPLE_KEYWORDS     VARCHAR(1000)
        COMMENT 'Comma-separated keywords CoCo uses for classification',
    PARENT_DOMAIN_ID     VARCHAR(50)
        COMMENT 'For sub-domains; NULL for top-level domains',
    ACTIVE_IND           BOOLEAN       NOT NULL DEFAULT TRUE,
    CREATED_AT           TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP(),
    UPDATED_AT           TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP(),
    CONSTRAINT PK_DOMAIN_TAXONOMY PRIMARY KEY (DOMAIN_ID)
);

-- ── Classification Staging Table ────────────────────────────
CREATE TABLE IF NOT EXISTS DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING (
    STAGING_ID                  NUMBER AUTOINCREMENT PRIMARY KEY,
    DATABASE_NAME               VARCHAR(255)  NOT NULL,
    SCHEMA_NAME                 VARCHAR(255)  NOT NULL,
    TABLE_NAME                  VARCHAR(255)  NOT NULL,
    COLUMN_NAME                 VARCHAR(255),
        -- NULL means the classification is at the TABLE level
    SUGGESTED_DOMAIN            VARCHAR(50)   NOT NULL,
    SECONDARY_DOMAIN_SUGGESTION VARCHAR(50),
    CONFIDENCE_SCORE            VARCHAR(10)   NOT NULL
        COMMENT 'HIGH, MEDIUM, or LOW',
    CLASSIFICATION_RATIONALE    VARCHAR(1000)
        COMMENT 'CoCo explanation of why this domain was chosen',
    REVIEW_STATUS               VARCHAR(20)   NOT NULL DEFAULT 'PENDING'
        COMMENT 'PENDING | APPROVED | REJECTED | OVERRIDDEN',
    OVERRIDE_DOMAIN             VARCHAR(50)
        COMMENT 'Set by reviewer when overriding the suggested domain',
    REVIEWED_BY                 VARCHAR(255),
    REVIEWED_AT                 TIMESTAMP_NTZ,
    REVIEW_NOTES                VARCHAR(1000),
    TAGGED_IND                  BOOLEAN       NOT NULL DEFAULT FALSE
        COMMENT 'TRUE once Snowflake TAG has been applied',
    TAGGED_AT                   TIMESTAMP_NTZ,
    TAGGED_BY                   VARCHAR(255),
    CLASSIFIED_BY               VARCHAR(255)  NOT NULL DEFAULT CURRENT_USER(),
    CLASSIFIED_AT               TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP()
);

-- ── Approved Classifications Table (post-review archive) ────
CREATE TABLE IF NOT EXISTS DOMAIN_CATALOG.REVIEW.CLASSIFICATION_APPROVED (
    APPROVED_ID                 NUMBER AUTOINCREMENT PRIMARY KEY,
    STAGING_ID                  NUMBER        NOT NULL,
    DATABASE_NAME               VARCHAR(255)  NOT NULL,
    SCHEMA_NAME                 VARCHAR(255)  NOT NULL,
    TABLE_NAME                  VARCHAR(255)  NOT NULL,
    COLUMN_NAME                 VARCHAR(255),
    FINAL_DOMAIN                VARCHAR(50)   NOT NULL
        COMMENT 'Approved domain — may differ from SUGGESTED_DOMAIN if overridden',
    CONFIDENCE_SCORE            VARCHAR(10)   NOT NULL,
    CLASSIFICATION_RATIONALE    VARCHAR(1000),
    REVIEWED_BY                 VARCHAR(255)  NOT NULL,
    REVIEWED_AT                 TIMESTAMP_NTZ NOT NULL,
    REVIEW_NOTES                VARCHAR(1000),
    TAGGED_AT                   TIMESTAMP_NTZ,
    TAGGED_BY                   VARCHAR(255),
    ARCHIVED_AT                 TIMESTAMP_NTZ NOT NULL DEFAULT CURRENT_TIMESTAMP()
);

-- ── Native Snowflake TAG Object ──────────────────────────────
-- Single tag with allowed values = all domain IDs
-- Applied at the TABLE level; column-level tagging is also supported

CREATE TAG IF NOT EXISTS DOMAIN_CATALOG.GOVERNANCE.DOMAIN_TAG
    ALLOWED_VALUES
        'CLAIMS',
        'MEMBERS',
        'PROVIDERS',
        'CLINICAL',
        'PHARMACY',
        'FINANCE',
        'OPERATIONS',
        'REFERENCE',
        'GOVERNANCE',
        'ANALYTICS',
        'UNCLASSIFIED'
    COMMENT = 'Healthcare payer data domain tag — applied after human review';

-- ── Progress View ────────────────────────────────────────────
-- Created in 02_progress_view.sql after taxonomy is seeded

-- ── Verification Queries ─────────────────────────────────────
-- Run these to confirm setup succeeded:

-- SHOW TAGS IN SCHEMA DOMAIN_CATALOG.GOVERNANCE;
-- SELECT * FROM DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY;
-- DESCRIBE TABLE DOMAIN_CATALOG.REVIEW.CLASSIFICATION_STAGING;
-- DESCRIBE TABLE DOMAIN_CATALOG.REVIEW.CLASSIFICATION_APPROVED;
