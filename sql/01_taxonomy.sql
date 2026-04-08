-- SPDX-License-Identifier: Apache-2.0
-- Copyright 2026 Braedon Hill

-- ============================================================
-- CoCo Domain Classification — Taxonomy Seed Script
-- Ski Co. Enterprise Data Enablement
-- Author: Braedon Hill, Snowflake SE
-- Date: 2026-03-31
--
-- PURPOSE:
--   Seeds the 10-domain healthcare payer taxonomy into
--   DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY.
--
-- INSTRUCTIONS FOR SKI CO. TEAM:
--   Review each domain. Add sub-domains, modify descriptions,
--   or add/remove domains to match your vocabulary BEFORE
--   running the first classification scan.
--
-- PREREQUISITES:
--   00_setup.sql must be run first.
-- ============================================================

INSERT INTO DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY (
    DOMAIN_ID,
    DOMAIN_NAME,
    DOMAIN_DESCRIPTION,
    EXAMPLE_KEYWORDS,
    PARENT_DOMAIN_ID,
    ACTIVE_IND
)
SELECT * FROM VALUES
    (
        'CLAIMS',
        'Claims',
        'Medical, dental, vision, and behavioral health claims. Includes adjudication, payments, service lines, remittances, and EOB data.',
        'claim,adjudic,remit,eob,paid,billed,allowed,service_line,proc_code,cpt,hcpcs,revenue_code,claim_line,claim_id,dos,date_of_service,claim_status',
        NULL,
        TRUE
    ),
    (
        'MEMBERS',
        'Members & Enrollment',
        'Member demographics, enrollment history, eligibility, plan assignment, group data, and subscriber relationships.',
        'member,enroll,eligib,subscriber,dependent,beneficiar,demograph,group,plan_type,coverage,member_id,person_id,birth_dt,gender,address',
        NULL,
        TRUE
    ),
    (
        'PROVIDERS',
        'Providers',
        'Provider directory, credentialing, network status, NPI, specialty, group affiliations, and provider contracts.',
        'provider,npi,physician,facility,network,credent,specialty,directory,tin,practitioner,hospital,clinic,provider_id,npi_name,provider_type',
        NULL,
        TRUE
    ),
    (
        'CLINICAL',
        'Clinical',
        'Diagnoses, procedures, risk scores, care gaps, HEDIS measures, chronic condition flags, and clinical encounter data.',
        'dx,diag,icd,cpt,hedis,risk,chronic,condition,encounter,clinical,raf,hcc,gap,measure,score,diagnosis,procedure,acuity',
        NULL,
        TRUE
    ),
    (
        'PHARMACY',
        'Pharmacy',
        'Prescription drug claims, formulary management, NDC codes, pharmacy network, drug utilization, and specialty pharmacy.',
        'pharm,drug,rx,ndc,formulary,prescription,dispens,days_supply,quantity,drug_name,fill_date,pharmacy,medication,daw,brand,generic',
        NULL,
        TRUE
    ),
    (
        'FINANCE',
        'Finance',
        'Premiums, capitation, medical loss ratio, reserves, accounts payable/receivable, budgets, and financial reporting.',
        'premium,capitat,mlr,reserve,revenue,budget,payment,financial,remit,receivable,payable,cost,expense,actuarial,incurred,pmpm,spend',
        NULL,
        TRUE
    ),
    (
        'OPERATIONS',
        'Operations',
        'Call center, appeals, grievances, prior authorizations, care management workflows, and operational performance data.',
        'appeal,grievanc,auth,prior_auth,call,case,care_mgmt,workflow,queue,complaint,resolution,turnaround,tat,auth_id,grievance_id,call_id',
        NULL,
        TRUE
    ),
    (
        'REFERENCE',
        'Reference & Lookup',
        'Code tables, geographic reference, plan type lookups, ICD/CPT code dictionaries, and other taxonomy/reference data.',
        'ref_,lkp_,lookup,code,taxonomy,zip,state,type_cd,icd_desc,cpt_desc,county,region,language_cd,race_cd,gender_cd,benefit_cd',
        NULL,
        TRUE
    ),
    (
        'GOVERNANCE',
        'Governance & Audit',
        'Data quality metrics, audit logs, data lineage, access history, consent management, and HIPAA compliance tracking.',
        'audit,lineage,consent,mask,phi,hipaa,access_log,quality,dq_,data_owner,sensitivity,classification,compliance,retention,purge',
        NULL,
        TRUE
    ),
    (
        'ANALYTICS',
        'Analytics & Reporting',
        'Derived metrics, aggregated KPIs, data mart outputs, dashboard data, trend analysis, and executive reporting tables.',
        'metric,kpi,report,dashboard,summary,agg_,total_,pmpm,trend,mart,dim_,fact_,rpt_,score_,rate_,ratio,benchmark,variance',
        NULL,
        TRUE
    )
AS vals (DOMAIN_ID, DOMAIN_NAME, DOMAIN_DESCRIPTION, EXAMPLE_KEYWORDS, PARENT_DOMAIN_ID, ACTIVE_IND);

-- ── Verification ─────────────────────────────────────────────
-- SELECT DOMAIN_ID, DOMAIN_NAME FROM DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY ORDER BY DOMAIN_ID;
-- Expected: 10 rows

-- ── Adding Sub-Domains (Example) ─────────────────────────────
-- To add a sub-domain (e.g., splitting CLAIMS into MEDICAL_CLAIMS and DENTAL_CLAIMS):
--
-- INSERT INTO DOMAIN_CATALOG.REFERENCE.DOMAIN_TAXONOMY
-- (DOMAIN_ID, DOMAIN_NAME, DOMAIN_DESCRIPTION, EXAMPLE_KEYWORDS, PARENT_DOMAIN_ID, ACTIVE_IND)
-- VALUES
-- ('CLAIMS_MEDICAL', 'Medical Claims', 'Professional and facility medical claims only.', 'medical,facility,ub04,cms1500', 'CLAIMS', TRUE),
-- ('CLAIMS_DENTAL', 'Dental Claims', 'Dental claims and dental benefit data.', 'dental,ada,tooth,procedure_cd', 'CLAIMS', TRUE);
--
-- Then add the new DOMAIN_ID to the DOMAIN_TAG allowed values:
-- ALTER TAG DOMAIN_CATALOG.GOVERNANCE.DOMAIN_TAG ADD ALLOWED_VALUES 'CLAIMS_MEDICAL', 'CLAIMS_DENTAL';
