-- Module 7: Knowledge retention, selective reuse and recombination
-- GoogleSQL; requires original M4 and final fig5 tables.

/*==============================================================================
R4.2A — COMPACT KNOWLEDGE RETENTION ANALYTICAL INPUT

NEW REVISION TABLE

Preserve:
    Original focal-paper universe
    Original citation-window eligibility
    Original reference denominators
    Original retention outcomes
    Original direct-reuse outcomes

Do not:
    Reconstruct citation edges
    Replace original analytical tables
    Restrict focal years at construction
    Assign zero to conditional outcomes
==============================================================================*/

CREATE OR REPLACE TABLE
    `aiwriting-488923.redo.rev_r4_retention_paper`

CLUSTER BY
    accepted_year,
    subfield_id,
    focal_first_author_id

AS

SELECT

    /*----------------------------------------------------------------------
    IDENTIFIERS AND EXPOSURE
    ----------------------------------------------------------------------*/

    r.openalex_id,
    r.focal_first_author_id,
    r.accepted_date,
    r.accepted_year,
    r.accepted_month_date,

    r.ai_score,
    r.n_ai_sentences,
    r.log_ai_sentences,

    r.topic_id,
    r.subfield_id,
    r.field_id,
    r.domain_id,
    r.source_id,

    /*----------------------------------------------------------------------
    FOCAL PAPER CHARACTERISTICS
    ----------------------------------------------------------------------*/

    r.authors_count,
    r.all_authors_resolved,

    r.work_type,
    r.is_article,
    r.is_review,

    r.career_stage,
    r.approximate_career_age,
    r.openalex_prior_article_review_count,
    r.prior_corpus_papers,

    r.reference_count,
    r.reference_count_raw,
    r.reference_count_resolved,
    r.reference_count_temporally_valid,

    /*----------------------------------------------------------------------
    ORIGINAL ELIGIBILITY FLAGS
    ----------------------------------------------------------------------*/

    r.citation_start_date,
    r.followup_12m_date,
    r.followup_24m_date,
    r.followup_36m_date,

    r.eligible_12m,
    r.eligible_24m,
    r.eligible_36m,

    r.retention_eligible_3plus_refs,

    r.openalex_work_unmatched,

    /*----------------------------------------------------------------------
    REFERENCE COMPOSITION
    ----------------------------------------------------------------------*/

    r.mean_reference_age_years,
    r.median_reference_age_years,
    r.p25_reference_age_years,
    r.p75_reference_age_years,

    r.mean_log_prior_citations,
    r.median_log_prior_citations,

    r.share_refs_uncited_before_focal_year,

    r.share_refs_age_lt3,
    r.share_refs_age_3_5,
    r.share_refs_age_6_10,
    r.share_refs_age_11plus,

    r.share_refs_same_topic,
    r.share_refs_same_subfield,
    r.share_refs_same_field,
    r.share_refs_same_domain,
    r.share_refs_outside_field,
    r.share_refs_outside_domain,

    r.n_reference_topics,
    r.reference_topic_entropy,

    r.n_reference_subfields,
    r.reference_subfield_entropy,

    r.n_reference_fields,
    r.reference_field_entropy,

    r.share_references_resolved,
    r.share_references_temporally_valid,
    r.share_references_after_focal,

    /*----------------------------------------------------------------------
    CITATION INCIDENCE AND OPPORTUNITIES
    ----------------------------------------------------------------------*/

    r.cited_within_12m,
    r.cited_within_24m,
    r.cited_within_36m,

    r.externally_cited_within_12m,
    r.externally_cited_within_24m,
    r.externally_cited_within_36m,

    r.n_descendants_12m,
    r.n_descendants_24m,
    r.n_descendants_36m,

    r.n_external_descendants_12m,
    r.n_external_descendants_24m,
    r.n_external_descendants_36m,

    /*----------------------------------------------------------------------
    UNCONDITIONAL RETENTION
    ----------------------------------------------------------------------*/

    r.retention_breadth_12m_all_unconditional,
    r.retention_breadth_24m_all_unconditional,
    r.retention_breadth_36m_all_unconditional,

    /*----------------------------------------------------------------------
    CONDITIONAL RETENTION
    ----------------------------------------------------------------------*/

    r.retention_breadth_12m_all_conditional,
    r.retention_breadth_24m_all_conditional,
    r.retention_breadth_36m_all_conditional,

    /*----------------------------------------------------------------------
    EXTERNAL CONDITIONAL RETENTION
    ----------------------------------------------------------------------*/

    r.retention_breadth_12m_external_conditional,
    r.retention_breadth_24m_external_conditional,
    r.retention_breadth_36m_external_conditional,

    /*----------------------------------------------------------------------
    ALTERNATIVE VALID-REFERENCE DENOMINATOR
    ----------------------------------------------------------------------*/

    r.retention_breadth_12m_valid_refs_conditional,
    r.retention_breadth_24m_valid_refs_conditional,
    r.retention_breadth_36m_valid_refs_conditional,

    /*----------------------------------------------------------------------
    RETAINED PREDECESSOR COUNTS
    ----------------------------------------------------------------------*/

    r.retained_predecessors_12m_all,
    r.retained_predecessors_24m_all,
    r.retained_predecessors_36m_all,

    r.retained_predecessors_12m_external,
    r.retained_predecessors_24m_external,
    r.retained_predecessors_36m_external,

    /*----------------------------------------------------------------------
    DIRECT REFERENCE REUSE — 24 MONTHS

    Preserve the original pair-level aggregation
    and its denominators.
    ----------------------------------------------------------------------*/

    d.focal_reference_count
        AS direct_reuse_reference_count,

    d.n_descendant_pairs,

    d.n_external_descendant_pairs,

    d.mean_pair_reuse_rate,

    d.mean_external_pair_reuse_rate,

    d.mean_citing_reference_count,

    d.mean_citation_lag_days,

    d.share_descendants_with_any_reuse,

    d.share_external_descendants_with_any_reuse

FROM
    `aiwriting-488923.redo.m4_retention_summary` AS r

LEFT JOIN
    `aiwriting-488923.redo.m4_direct_reuse_author_24m` AS d

    ON r.openalex_id = d.focal_openalex_id;

/*==============================================================================
R4.2B — RETENTION ANALYTICAL INPUT QC
==============================================================================*/

SELECT

    COUNT(*) AS n_rows,

    COUNT(DISTINCT openalex_id)
        AS n_unique_papers,

    COUNT(DISTINCT focal_first_author_id)
        AS n_authors,

    COUNTIF(focal_first_author_id IS NULL)
        AS missing_author,

    COUNTIF(subfield_id IS NULL)
        AS missing_subfield,

    COUNTIF(ai_score IS NULL)
        AS missing_ai,

    COUNTIF(ai_score < 0 OR ai_score > 1)
        AS invalid_ai,

    COUNTIF(retention_eligible_3plus_refs)
        AS n_3plus_refs,

    COUNTIF(
        eligible_12m
        AND retention_eligible_3plus_refs
    ) AS eligible_retention_12m,

    COUNTIF(
        eligible_24m
        AND retention_eligible_3plus_refs
    ) AS eligible_retention_24m,

    COUNTIF(
        eligible_36m
        AND retention_eligible_3plus_refs
    ) AS eligible_retention_36m,

    COUNTIF(
        eligible_12m
        AND NOT cited_within_12m
        AND retention_breadth_12m_all_unconditional != 0
    ) AS invalid_uncited_retention_12m,

    COUNTIF(
        eligible_24m
        AND NOT cited_within_24m
        AND retention_breadth_24m_all_unconditional != 0
    ) AS invalid_uncited_retention_24m,

    COUNTIF(
        eligible_12m
        AND NOT cited_within_12m
        AND retention_breadth_12m_all_conditional IS NOT NULL
    ) AS unexpected_conditional_12m,

    COUNTIF(
        eligible_24m
        AND NOT externally_cited_within_24m
        AND retention_breadth_24m_external_conditional IS NOT NULL
    ) AS unexpected_external_conditional_24m,

    COUNTIF(
        eligible_24m
        AND n_descendant_pairs > 0
    ) AS direct_reuse_support_24m,

    COUNTIF(
        eligible_24m
        AND n_external_descendant_pairs > 0
    ) AS external_direct_reuse_support_24m,

    COUNTIF(
        n_external_descendant_pairs > n_descendant_pairs
    ) AS invalid_pair_counts,

    COUNTIF(
        mean_pair_reuse_rate < 0
        OR mean_pair_reuse_rate > 1
        OR mean_external_pair_reuse_rate < 0
        OR mean_external_pair_reuse_rate > 1
    ) AS invalid_direct_reuse_rates

FROM
    `aiwriting-488923.redo.rev_r4_retention_paper`;

/*==============================================================================
R4.2C — RETENTION OUTCOME SUPPORT BY PERIOD AND HORIZON
==============================================================================*/

WITH base AS (

    SELECT

        *,

        CASE

            WHEN accepted_date >= DATE '2023-07-01'
                THEN 'Established AI era'

            WHEN accepted_date >= DATE '2022-10-01'
                THEN 'Transition'

            WHEN accepted_date >= DATE '2019-01-01'
                THEN 'Recent pre-AI'

            ELSE 'Earlier historical'

        END AS period

    FROM
        `aiwriting-488923.redo.rev_r4_retention_paper`

    WHERE
        retention_eligible_3plus_refs

        AND focal_first_author_id IS NOT NULL

        AND ai_score IS NOT NULL

        AND subfield_id IS NOT NULL

),

long_format AS (

    SELECT

        period,
        openalex_id,
        focal_first_author_id,
        ai_score,

        h.*

    FROM base,

    UNNEST([

        STRUCT(

            12 AS horizon,

            eligible_12m AS eligible,

            cited_within_12m AS cited,

            externally_cited_within_12m
                AS externally_cited,

            n_descendants_12m AS n_descendants,

            n_external_descendants_12m
                AS n_external_descendants,

            retention_breadth_12m_all_unconditional
                AS retention_unconditional,

            retention_breadth_12m_all_conditional
                AS retention_conditional,

            retention_breadth_12m_external_conditional
                AS retention_external

        ),

        STRUCT(

            24,

            eligible_24m,

            cited_within_24m,

            externally_cited_within_24m,

            n_descendants_24m,

            n_external_descendants_24m,

            retention_breadth_24m_all_unconditional,

            retention_breadth_24m_all_conditional,

            retention_breadth_24m_external_conditional

        ),

        STRUCT(

            36,

            eligible_36m,

            cited_within_36m,

            externally_cited_within_36m,

            n_descendants_36m,

            n_external_descendants_36m,

            retention_breadth_36m_all_unconditional,

            retention_breadth_36m_all_conditional,

            retention_breadth_36m_external_conditional

        )

    ]) AS h

)

SELECT

    period,
    horizon,

    COUNT(*) AS n_eligible,

    COUNT(DISTINCT focal_first_author_id)
        AS n_authors,

    COUNTIF(cited)
        AS n_cited,

    COUNTIF(externally_cited)
        AS n_externally_cited,

    COUNT(retention_unconditional)
        AS n_valid_unconditional,

    COUNT(retention_conditional)
        AS n_valid_conditional,

    COUNT(retention_external)
        AS n_valid_external,

    AVG(ai_score)
        AS mean_ai_score,

    AVG(CAST(cited AS INT64))
        AS citation_incidence,

    AVG(CAST(externally_cited AS INT64))
        AS external_citation_incidence,

    AVG(n_descendants)
        AS mean_descendants,

    AVG(n_external_descendants)
        AS mean_external_descendants,

    AVG(retention_unconditional)
        AS mean_retention_unconditional,

    AVG(retention_conditional)
        AS mean_retention_conditional,

    AVG(retention_external)
        AS mean_retention_external

FROM long_format

WHERE eligible

GROUP BY period, horizon

ORDER BY period, horizon;

/*==============================================================================
R4.3A — SELECTIVE RETENTION ANALYTICAL SUPPORT

Read-only audit.

Use final adopted category tables.
Restrict to July 2023 onward.
No upstream reconstruction.
==============================================================================*/

WITH category_data AS (

    SELECT
        'Boundary' AS dimension,
        12 AS horizon,
        focal_openalex_id,
        focal_first_author_id,
        focal_subfield_id,
        accepted_month,
        ai_score,
        boundary_group AS category,
        n_references,
        external_citing_opportunities,
        reuse_events,
        reference_opportunities,
        retention_rate,
        loss_events

    FROM `aiwriting-488923.redo.fig5_final_boundary_12m`

    UNION ALL

    SELECT
        'Boundary',
        24,
        focal_openalex_id,
        focal_first_author_id,
        focal_subfield_id,
        accepted_month,
        ai_score,
        boundary_group,
        n_references,
        external_citing_opportunities,
        reuse_events,
        reference_opportunities,
        retention_rate,
        loss_events

    FROM `aiwriting-488923.redo.fig5_final_boundary_24m`

    UNION ALL

    SELECT
        'Distinctiveness',
        12,
        focal_openalex_id,
        focal_first_author_id,
        focal_subfield_id,
        accepted_month,
        ai_score,
        topic_redundancy_group,
        n_references,
        external_citing_opportunities,
        reuse_events,
        reference_opportunities,
        retention_rate,
        loss_events

    FROM `aiwriting-488923.redo.fig5_final_distinctive_12m`

    UNION ALL

    SELECT
        'Distinctiveness',
        24,
        focal_openalex_id,
        focal_first_author_id,
        focal_subfield_id,
        accepted_month,
        ai_score,
        topic_redundancy_group,
        n_references,
        external_citing_opportunities,
        reuse_events,
        reference_opportunities,
        retention_rate,
        loss_events

    FROM `aiwriting-488923.redo.fig5_final_distinctive_24m`

)

SELECT
    dimension,
    horizon,
    category,

    COUNT(*) AS n_category_rows,

    COUNT(DISTINCT focal_openalex_id)
        AS n_focal_papers,

    COUNT(DISTINCT focal_first_author_id)
        AS n_authors,

    MIN(accepted_month) AS min_month,
    MAX(accepted_month) AS max_month,

    COUNTIF(focal_first_author_id IS NULL)
        AS missing_author,

    COUNTIF(focal_subfield_id IS NULL)
        AS missing_subfield,

    COUNTIF(ai_score IS NULL)
        AS missing_ai,

    COUNTIF(
        reference_opportunities IS NULL
        OR reference_opportunities <= 0
    ) AS invalid_opportunities,

    COUNTIF(
        reference_opportunities
        != n_references * external_citing_opportunities
    ) AS denominator_violations,

    COUNTIF(
        reuse_events < 0
        OR reuse_events > reference_opportunities
    ) AS invalid_reuse_events,

    COUNTIF(
        loss_events + reuse_events
        != reference_opportunities
    ) AS loss_identity_violations,

    COUNTIF(
        retention_rate IS NULL
        OR retention_rate NOT BETWEEN 0 AND 1
    ) AS invalid_retention,

    COUNTIF(
        ABS(
            retention_rate
            - SAFE_DIVIDE(
                reuse_events,
                reference_opportunities
            )
        ) > 1e-9
    ) AS retention_identity_violations,

    SUM(reference_opportunities)
        AS total_reference_opportunities,

    SUM(reuse_events)
        AS total_reuse_events,

    ROUND(AVG(ai_score), 6)
        AS mean_ai_score,

    ROUND(AVG(retention_rate), 6)
        AS mean_paper_category_retention,

    ROUND(
        SAFE_DIVIDE(
            SUM(reuse_events),
            SUM(reference_opportunities)
        ),
        6
    ) AS opportunity_weighted_retention

FROM category_data

WHERE accepted_month >= DATE '2023-07-01'

GROUP BY
    dimension,
    horizon,
    category

ORDER BY
    dimension,
    horizon,
    category;

/*==============================================================================
R4.3B — WITHIN-PAPER CATEGORY SUPPORT

Read-only audit.
==============================================================================*/

WITH category_data AS (

    SELECT
        'Boundary' AS dimension,
        12 AS horizon,
        focal_openalex_id,
        focal_first_author_id,
        boundary_group AS category

    FROM `aiwriting-488923.redo.fig5_final_boundary_12m`

    WHERE accepted_month >= DATE '2023-07-01'
      AND reference_opportunities > 0

    UNION ALL

    SELECT
        'Boundary',
        24,
        focal_openalex_id,
        focal_first_author_id,
        boundary_group

    FROM `aiwriting-488923.redo.fig5_final_boundary_24m`

    WHERE accepted_month >= DATE '2023-07-01'
      AND reference_opportunities > 0

    UNION ALL

    SELECT
        'Distinctiveness',
        12,
        focal_openalex_id,
        focal_first_author_id,
        topic_redundancy_group

    FROM `aiwriting-488923.redo.fig5_final_distinctive_12m`

    WHERE accepted_month >= DATE '2023-07-01'
      AND reference_opportunities > 0

    UNION ALL

    SELECT
        'Distinctiveness',
        24,
        focal_openalex_id,
        focal_first_author_id,
        topic_redundancy_group

    FROM `aiwriting-488923.redo.fig5_final_distinctive_24m`

    WHERE accepted_month >= DATE '2023-07-01'
      AND reference_opportunities > 0

),

paper_support AS (

    SELECT
        dimension,
        horizon,
        focal_openalex_id,

        ANY_VALUE(focal_first_author_id)
            AS focal_first_author_id,

        COUNT(*) AS n_rows,

        COUNT(DISTINCT category)
            AS n_categories,

        STRING_AGG(
            DISTINCT category,
            ' | '
            ORDER BY category
        ) AS category_combination

    FROM category_data

    GROUP BY
        dimension,
        horizon,
        focal_openalex_id

)

SELECT
    dimension,
    horizon,
    n_categories,
    category_combination,

    COUNT(*) AS n_papers,

    COUNT(DISTINCT focal_first_author_id)
        AS n_authors,

    COUNTIF(n_rows != n_categories)
        AS duplicate_category_papers

FROM paper_support

GROUP BY
    dimension,
    horizon,
    n_categories,
    category_combination

ORDER BY
    dimension,
    horizon,
    n_categories DESC,
    n_papers DESC;

/*==============================================================================
R4.3C — WITHIN-PAPER SELECTIVE RETENTION

NEW REVISION ANALYTICAL TABLE

Preserve:
    Original category definitions
    Original reference-opportunity denominators
    Original external reuse events
    Complete 12/24-month follow-up

Construct:
    Paper-level category-specific retention rates
    Paper-level category-specific opportunity counts
    Direct within-paper retention contrasts

No upstream reconstruction.
==============================================================================*/

CREATE OR REPLACE TABLE
    `aiwriting-488923.redo.rev_r43_selective_retention`

CLUSTER BY
    horizon,
    dimension,
    subfield_id

AS

WITH category_data AS (

    SELECT
        'Boundary' AS dimension,
        12 AS horizon,
        focal_openalex_id,
        focal_first_author_id,
        focal_subfield_id,
        accepted_month,
        ai_score,
        focal_reference_count,

        CASE boundary_group
            WHEN 'Same subfield' THEN 'baseline'
            WHEN 'Cross-subfield; same field' THEN 'middle'
            WHEN 'Cross-field' THEN 'distinct'
        END AS category,

        n_references,
        external_citing_opportunities,
        reference_opportunities,
        reuse_events,
        retention_rate

    FROM `aiwriting-488923.redo.fig5_final_boundary_12m`

    UNION ALL

    SELECT
        'Boundary',
        24,
        focal_openalex_id,
        focal_first_author_id,
        focal_subfield_id,
        accepted_month,
        ai_score,
        focal_reference_count,

        CASE boundary_group
            WHEN 'Same subfield' THEN 'baseline'
            WHEN 'Cross-subfield; same field' THEN 'middle'
            WHEN 'Cross-field' THEN 'distinct'
        END,

        n_references,
        external_citing_opportunities,
        reference_opportunities,
        reuse_events,
        retention_rate

    FROM `aiwriting-488923.redo.fig5_final_boundary_24m`

    UNION ALL

    SELECT
        'Distinctiveness',
        12,
        focal_openalex_id,
        focal_first_author_id,
        focal_subfield_id,
        accepted_month,
        ai_score,
        focal_reference_count,

        CASE topic_redundancy_group
            WHEN 'High redundancy (4+)' THEN 'baseline'
            WHEN 'Low redundancy (2-3)' THEN 'middle'
            WHEN 'Unique topic' THEN 'distinct'
        END,

        n_references,
        external_citing_opportunities,
        reference_opportunities,
        reuse_events,
        retention_rate

    FROM `aiwriting-488923.redo.fig5_final_distinctive_12m`

    UNION ALL

    SELECT
        'Distinctiveness',
        24,
        focal_openalex_id,
        focal_first_author_id,
        focal_subfield_id,
        accepted_month,
        ai_score,
        focal_reference_count,

        CASE topic_redundancy_group
            WHEN 'High redundancy (4+)' THEN 'baseline'
            WHEN 'Low redundancy (2-3)' THEN 'middle'
            WHEN 'Unique topic' THEN 'distinct'
        END,

        n_references,
        external_citing_opportunities,
        reference_opportunities,
        reuse_events,
        retention_rate

    FROM `aiwriting-488923.redo.fig5_final_distinctive_24m`

),

pivoted AS (

    SELECT
        dimension,
        horizon,
        focal_openalex_id,

        ANY_VALUE(focal_first_author_id)
            AS author_id,

        ANY_VALUE(focal_subfield_id)
            AS subfield_id,

        ANY_VALUE(accepted_month)
            AS accepted_month,

        ANY_VALUE(ai_score)
            AS ai_score,

        ANY_VALUE(focal_reference_count)
            AS focal_reference_count,

        ANY_VALUE(external_citing_opportunities)
            AS external_citing_opportunities,

        COUNT(*) AS n_categories,

        /* Metadata consistency */

        COUNT(DISTINCT focal_first_author_id)
            AS n_author_values,

        COUNT(DISTINCT focal_subfield_id)
            AS n_subfield_values,

        COUNT(DISTINCT accepted_month)
            AS n_month_values,

        COUNT(DISTINCT ai_score)
            AS n_ai_values,

        COUNT(DISTINCT focal_reference_count)
            AS n_reference_count_values,

        COUNT(DISTINCT external_citing_opportunities)
            AS n_citation_opportunity_values,

        /* Category-specific retention */

        MAX(IF(
            category = 'baseline',
            retention_rate,
            NULL
        )) AS retention_baseline,

        MAX(IF(
            category = 'middle',
            retention_rate,
            NULL
        )) AS retention_middle,

        MAX(IF(
            category = 'distinct',
            retention_rate,
            NULL
        )) AS retention_distinct,

        /* Category-specific reference counts */

        MAX(IF(
            category = 'baseline',
            n_references,
            NULL
        )) AS references_baseline,

        MAX(IF(
            category = 'middle',
            n_references,
            NULL
        )) AS references_middle,

        MAX(IF(
            category = 'distinct',
            n_references,
            NULL
        )) AS references_distinct,

        /* Category-specific opportunities */

        MAX(IF(
            category = 'baseline',
            reference_opportunities,
            NULL
        )) AS opportunities_baseline,

        MAX(IF(
            category = 'middle',
            reference_opportunities,
            NULL
        )) AS opportunities_middle,

        MAX(IF(
            category = 'distinct',
            reference_opportunities,
            NULL
        )) AS opportunities_distinct,

        /* Successful reuse events */

        MAX(IF(
            category = 'baseline',
            reuse_events,
            NULL
        )) AS reuse_baseline,

        MAX(IF(
            category = 'middle',
            reuse_events,
            NULL
        )) AS reuse_middle,

        MAX(IF(
            category = 'distinct',
            reuse_events,
            NULL
        )) AS reuse_distinct,

        SUM(reference_opportunities)
            AS total_classified_opportunities,

        SUM(reuse_events)
            AS total_classified_reuse

    FROM category_data

    WHERE accepted_month >= DATE '2023-07-01'
      AND reference_opportunities > 0
      AND category IS NOT NULL

    GROUP BY
        dimension,
        horizon,
        focal_openalex_id

)

SELECT
    *,

    retention_middle - retention_baseline
        AS contrast_middle,

    retention_distinct - retention_baseline
        AS contrast_distinct,

    SAFE_DIVIDE(
        total_classified_reuse,
        total_classified_opportunities
    ) AS overall_classified_retention,

    /* Opportunity-balanced contrast weights */

    SAFE_DIVIDE(
        CAST(opportunities_middle AS FLOAT64)
        * opportunities_baseline,

        opportunities_middle
        + opportunities_baseline

    ) AS weight_middle,

    SAFE_DIVIDE(
        CAST(opportunities_distinct AS FLOAT64)
        * opportunities_baseline,

        opportunities_distinct
        + opportunities_baseline

    ) AS weight_distinct

FROM pivoted;

/*==============================================================================
R4.3D — COMPACT ANALYTICAL TABLE QC
==============================================================================*/

SELECT
    dimension,
    horizon,

    COUNT(*) AS n_papers,

    COUNT(DISTINCT focal_openalex_id)
        AS n_unique_papers,

    COUNT(DISTINCT author_id)
        AS n_authors,

    COUNTIF(n_categories = 3)
        AS n_all_categories,

    COUNTIF(contrast_middle IS NOT NULL)
        AS n_middle_contrast,

    COUNTIF(contrast_distinct IS NOT NULL)
        AS n_distinct_contrast,

    COUNTIF(
        n_author_values != 1
        OR n_subfield_values != 1
        OR n_month_values != 1
        OR n_ai_values != 1
        OR n_reference_count_values != 1
        OR n_citation_opportunity_values != 1
    ) AS metadata_inconsistencies,

    COUNTIF(
        contrast_middle NOT BETWEEN -1 AND 1
        OR contrast_distinct NOT BETWEEN -1 AND 1
    ) AS invalid_contrasts,

    COUNTIF(
        contrast_middle IS NOT NULL
        AND (
            weight_middle IS NULL
            OR weight_middle <= 0
        )
    ) AS invalid_middle_weights,

    COUNTIF(
        contrast_distinct IS NOT NULL
        AND (
            weight_distinct IS NULL
            OR weight_distinct <= 0
        )
    ) AS invalid_distinct_weights,

    AVG(contrast_middle)
        AS mean_middle_contrast,

    AVG(contrast_distinct)
        AS mean_distinct_contrast,

    SAFE_DIVIDE(
        SUM(weight_middle * contrast_middle),
        SUM(weight_middle)
    ) AS weighted_middle_contrast,

    SAFE_DIVIDE(
        SUM(weight_distinct * contrast_distinct),
        SUM(weight_distinct)
    ) AS weighted_distinct_contrast,

    MIN(accepted_month) AS min_month,
    MAX(accepted_month) AS max_month

FROM
    `aiwriting-488923.redo.rev_r43_selective_retention`

GROUP BY
    dimension,
    horizon

ORDER BY
    dimension,
    horizon;
/*==============================================================================
R4.4D — MAIN RECOMBINATION OUTCOME AUDIT

Read-only audit of the final main analytical table.

Preserve:
    Established AI era: July 2023 onward
    Original eligibility flags
    Original recombination definitions

Distinguish:
    No observed transmission
    Observed transmission
    Conditional recombination characteristics
==============================================================================*/

WITH long_data AS (

    SELECT
        12 AS horizon,
        focal_openalex_id,
        focal_first_author_id,
        focal_subfield_id,
        accepted_date,
        ai_score,
        eligible_12m AS eligible,
        n_transmitted_pairs_12m AS n_pairs,
        mean_atypicality_5y_12m AS atypicality,
        share_never_seen_5y_12m AS never_seen,
        mean_pair_diffusion_12m AS diffusion,
        share_repeated_pairs_12m AS repeated,
        share_established_pairs_12m AS established

    FROM
        `aiwriting-488923.redo.fig5_recombination_focal_summary_final`

    UNION ALL

    SELECT
        24,
        focal_openalex_id,
        focal_first_author_id,
        focal_subfield_id,
        accepted_date,
        ai_score,
        eligible_24m,
        n_transmitted_pairs_24m,
        mean_atypicality_5y_24m,
        share_never_seen_5y_24m,
        mean_pair_diffusion_24m,
        share_repeated_pairs_24m,
        share_established_pairs_24m

    FROM
        `aiwriting-488923.redo.fig5_recombination_focal_summary_final`

)

SELECT
    horizon,

    COUNT(*) AS n_eligible,

    COUNT(DISTINCT focal_openalex_id)
        AS n_unique_papers,

    COUNT(DISTINCT focal_first_author_id)
        AS n_authors,

    MIN(accepted_date) AS min_date,
    MAX(accepted_date) AS max_date,

    COUNTIF(focal_first_author_id IS NULL)
        AS missing_author,

    COUNTIF(focal_subfield_id IS NULL)
        AS missing_subfield,

    COUNTIF(
        ai_score IS NULL
        OR ai_score NOT BETWEEN 0 AND 1
    ) AS invalid_ai,

    COUNTIF(n_pairs IS NULL)
        AS null_pair_count,

    COUNTIF(n_pairs = 0)
        AS zero_pair_count,

    COUNTIF(n_pairs > 0)
        AS positive_pair_count,

    COUNTIF(n_pairs < 0)
        AS invalid_pair_count,

    COUNTIF(atypicality IS NOT NULL)
        AS n_valid_atypicality,

    COUNTIF(never_seen IS NOT NULL)
        AS n_valid_never_seen,

    COUNTIF(diffusion IS NOT NULL)
        AS n_valid_diffusion,

    COUNTIF(
        COALESCE(n_pairs, 0) = 0
        AND atypicality IS NOT NULL
    ) AS unexpected_atypicality,

    COUNTIF(
        n_pairs > 0
        AND atypicality IS NULL
    ) AS missing_conditional_atypicality,

    COUNTIF(
        (atypicality IS NULL)
        != (never_seen IS NULL)

        OR

        (atypicality IS NULL)
        != (diffusion IS NULL)
    ) AS outcome_support_mismatches,

    COUNTIF(
        never_seen NOT BETWEEN 0 AND 1
        OR repeated NOT BETWEEN 0 AND 1
        OR established NOT BETWEEN 0 AND 1
    ) AS invalid_shares,

    COUNTIF(
        IS_NAN(atypicality)
        OR IS_INF(atypicality)
    ) AS invalid_atypicality,

    SAFE_DIVIDE(
        COUNTIF(n_pairs > 0),
        COUNT(*)
    ) AS transmission_incidence,

    AVG(ai_score)
        AS mean_ai_all,

    AVG(IF(
        n_pairs > 0,
        ai_score,
        NULL
    )) AS mean_ai_transmitted,

    AVG(IF(
        COALESCE(n_pairs, 0) = 0,
        ai_score,
        NULL
    )) AS mean_ai_not_transmitted,

    AVG(IF(
        n_pairs > 0,
        n_pairs,
        NULL
    )) AS mean_positive_pair_count,

    AVG(atypicality)
        AS mean_atypicality,

    STDDEV_SAMP(atypicality)
        AS sd_atypicality,

    AVG(never_seen)
        AS mean_never_seen,

    AVG(diffusion)
        AS mean_diffusion

FROM long_data

WHERE eligible IS TRUE
  AND accepted_date >= DATE '2023-07-01'

GROUP BY horizon

ORDER BY horizon;

/*==============================================================================
R4.4E — ORIGINAL ROBUSTNESS ANALYSIS #7

Read-only audit.

Do not redefine the original delta.
Determine its actual construction empirically.
==============================================================================*/

WITH long_data AS (

    SELECT
        12 AS horizon,

        focal_openalex_id,
        focal_first_author_id,
        focal_subfield_id,
        accepted_date,
        ai_score,

        eligible_12m AS eligible,

        sampled_candidate_pairs,
        total_candidate_pairs,

        mean_candidate_atypicality_5y
            AS candidate_mean,

        sd_candidate_atypicality_5y
            AS candidate_sd,

        mean_sampled_transmitted_atypicality_5y_12m
            AS sampled_transmitted_mean,

        full_mean_transmitted_atypicality_5y_12m
            AS full_transmitted_mean,

        sampled_transmitted_pairs_12m
            AS sampled_transmitted_pairs,

        full_transmitted_pairs_12m
            AS full_transmitted_pairs,

        delta_atypicality_12m
            AS stored_delta

    FROM
        `aiwriting-488923.redo.fig5_r7_focal_selective_transmission`

    UNION ALL

    SELECT
        24,

        focal_openalex_id,
        focal_first_author_id,
        focal_subfield_id,
        accepted_date,
        ai_score,

        eligible_24m,

        sampled_candidate_pairs,
        total_candidate_pairs,

        mean_candidate_atypicality_5y,
        sd_candidate_atypicality_5y,

        mean_sampled_transmitted_atypicality_5y_24m,
        full_mean_transmitted_atypicality_5y_24m,

        sampled_transmitted_pairs_24m,
        full_transmitted_pairs_24m,

        delta_atypicality_24m

    FROM
        `aiwriting-488923.redo.fig5_r7_focal_selective_transmission`

),

derived AS (

    SELECT
        *,

        sampled_transmitted_mean - candidate_mean
            AS sampled_delta,

        full_transmitted_mean - candidate_mean
            AS full_delta

    FROM long_data

    WHERE eligible IS TRUE
      AND accepted_date >= DATE '2023-07-01'

)

SELECT
    horizon,

    COUNT(*) AS n_eligible,

    COUNT(DISTINCT focal_openalex_id)
        AS n_unique_papers,

    COUNT(DISTINCT focal_first_author_id)
        AS n_authors,

    MIN(accepted_date) AS min_date,
    MAX(accepted_date) AS max_date,

    COUNTIF(candidate_mean IS NOT NULL)
        AS n_valid_candidate_mean,

    COUNTIF(sampled_transmitted_mean IS NOT NULL)
        AS n_valid_sampled_transmitted,

    COUNTIF(full_transmitted_mean IS NOT NULL)
        AS n_valid_full_transmitted,

    COUNTIF(stored_delta IS NOT NULL)
        AS n_valid_stored_delta,

    COUNTIF(
        stored_delta IS NOT NULL
        AND sampled_delta IS NOT NULL
    ) AS n_comparable_sampled_delta,

    COUNTIF(
        stored_delta IS NOT NULL
        AND full_delta IS NOT NULL
    ) AS n_comparable_full_delta,

    COUNTIF(
        ABS(stored_delta - sampled_delta) <= 1e-9
    ) AS matches_sampled_delta,

    COUNTIF(
        ABS(stored_delta - full_delta) <= 1e-9
    ) AS matches_full_delta,

    MAX(
        ABS(stored_delta - sampled_delta)
    ) AS max_sampled_delta_discrepancy,

    MAX(
        ABS(stored_delta - full_delta)
    ) AS max_full_delta_discrepancy,

    COUNTIF(
        sampled_candidate_pairs > total_candidate_pairs
    ) AS invalid_candidate_counts,

    COUNTIF(
        sampled_transmitted_pairs > sampled_candidate_pairs
    ) AS invalid_sampled_transmission_counts,

    COUNTIF(
        sampled_transmitted_pairs > full_transmitted_pairs
    ) AS invalid_transmission_count_order,

    COUNTIF(
        stored_delta IS NOT NULL
        AND candidate_mean IS NULL
    ) AS delta_without_candidate,

    AVG(sampled_candidate_pairs)
        AS mean_sampled_candidates,

    AVG(total_candidate_pairs)
        AS mean_total_candidates,

    AVG(
        SAFE_DIVIDE(
            sampled_candidate_pairs,
            total_candidate_pairs
        )
    ) AS mean_candidate_sampling_fraction,

    AVG(candidate_mean)
        AS mean_candidate_atypicality,

    AVG(candidate_sd)
        AS mean_candidate_sd,

    AVG(sampled_transmitted_mean)
        AS mean_sampled_transmitted_atypicality,

    AVG(full_transmitted_mean)
        AS mean_full_transmitted_atypicality,

    AVG(stored_delta)
        AS mean_stored_delta,

    STDDEV_SAMP(stored_delta)
        AS sd_stored_delta

FROM derived

GROUP BY horizon

ORDER BY horizon;

/*==============================================================================
R4.4F — MAIN ANALYSIS AND ORIGINAL R7 ALIGNMENT

Read-only comparison.
No overwriting or reconstruction.
==============================================================================*/

WITH matched AS (

    SELECT
        m.focal_openalex_id,

        m.focal_first_author_id AS main_author,
        r.focal_first_author_id AS r7_author,

        m.focal_subfield_id AS main_subfield,
        r.focal_subfield_id AS r7_subfield,

        m.accepted_date AS main_date,
        r.accepted_date AS r7_date,

        m.ai_score AS main_ai,
        r.ai_score AS r7_ai,

        m.focal_reference_count AS main_refs,
        r.focal_reference_count AS r7_refs,

        m.eligible_12m AS main_eligible_12m,
        r.eligible_12m AS r7_eligible_12m,

        m.eligible_24m AS main_eligible_24m,
        r.eligible_24m AS r7_eligible_24m,

        m.n_transmitted_pairs_12m AS main_pairs_12m,
        r.full_transmitted_pairs_12m AS r7_pairs_12m,

        m.n_transmitted_pairs_24m AS main_pairs_24m,
        r.full_transmitted_pairs_24m AS r7_pairs_24m,

        m.mean_atypicality_5y_12m AS main_atyp_12m,

        r.full_mean_transmitted_atypicality_5y_12m
            AS r7_atyp_12m,

        m.mean_atypicality_5y_24m AS main_atyp_24m,

        r.full_mean_transmitted_atypicality_5y_24m
            AS r7_atyp_24m

    FROM
        `aiwriting-488923.redo.fig5_recombination_focal_summary_final` m

    INNER JOIN
        `aiwriting-488923.redo.fig5_r7_focal_selective_transmission` r

    USING (focal_openalex_id)

    WHERE m.accepted_date >= DATE '2023-07-01'

),

long_data AS (

    SELECT
        12 AS horizon,
        main_author,
        r7_author,
        main_subfield,
        r7_subfield,
        main_date,
        r7_date,
        main_ai,
        r7_ai,
        main_refs,
        r7_refs,
        main_eligible_12m AS main_eligible,
        r7_eligible_12m AS r7_eligible,
        main_pairs_12m AS main_pairs,
        r7_pairs_12m AS r7_pairs,
        main_atyp_12m AS main_atyp,
        r7_atyp_12m AS r7_atyp

    FROM matched

    UNION ALL

    SELECT
        24,
        main_author,
        r7_author,
        main_subfield,
        r7_subfield,
        main_date,
        r7_date,
        main_ai,
        r7_ai,
        main_refs,
        r7_refs,
        main_eligible_24m,
        r7_eligible_24m,
        main_pairs_24m,
        r7_pairs_24m,
        main_atyp_24m,
        r7_atyp_24m

    FROM matched

)

SELECT
    horizon,

    COUNT(*) AS n_matched,

    COUNTIF(
        main_author IS DISTINCT FROM r7_author
    ) AS author_mismatches,

    COUNTIF(
        main_subfield IS DISTINCT FROM r7_subfield
    ) AS subfield_mismatches,

    COUNTIF(
        main_date IS DISTINCT FROM r7_date
    ) AS date_mismatches,

    COUNTIF(
        main_refs IS DISTINCT FROM r7_refs
    ) AS reference_count_mismatches,

    MAX(
        ABS(main_ai - r7_ai)
    ) AS max_ai_difference,

    COUNTIF(
        main_eligible IS DISTINCT FROM r7_eligible
    ) AS eligibility_mismatches,

    COUNTIF(
        main_eligible IS TRUE
        AND r7_eligible IS TRUE
    ) AS common_eligible,

    COUNTIF(
        main_eligible IS TRUE
        AND r7_eligible IS TRUE
        AND main_pairs > 0
        AND r7_pairs > 0
    ) AS common_positive_transmission,

    COUNTIF(
        main_eligible IS TRUE
        AND r7_eligible IS TRUE
        AND (
            (COALESCE(main_pairs, 0) > 0)
            !=
            (COALESCE(r7_pairs, 0) > 0)
        )
    ) AS transmission_support_mismatches,

    COUNTIF(
        main_eligible IS TRUE
        AND r7_eligible IS TRUE
        AND main_pairs > 0
        AND r7_pairs > 0
        AND main_pairs != r7_pairs
    ) AS positive_pair_count_mismatches,

    COUNTIF(
        main_eligible IS TRUE
        AND r7_eligible IS TRUE
        AND main_atyp IS NOT NULL
        AND r7_atyp IS NOT NULL
    ) AS n_comparable_atypicality,

    COUNTIF(
        main_eligible IS TRUE
        AND r7_eligible IS TRUE
        AND ABS(main_atyp - r7_atyp) <= 1e-9
    ) AS matching_atypicality,

    AVG(IF(
        main_eligible IS TRUE
        AND r7_eligible IS TRUE,
        ABS(main_atyp - r7_atyp),
        NULL
    )) AS mean_absolute_atypicality_difference,

    MAX(IF(
        main_eligible IS TRUE
        AND r7_eligible IS TRUE,
        ABS(main_atyp - r7_atyp),
        NULL
    )) AS max_atypicality_difference,

    CORR(
        IF(
            main_eligible IS TRUE
            AND r7_eligible IS TRUE,
            main_atyp,
            NULL
        ),
        IF(
            main_eligible IS TRUE
            AND r7_eligible IS TRUE,
            r7_atyp,
            NULL
        )
    ) AS atypicality_correlation

FROM long_data

GROUP BY horizon

ORDER BY horizon;
