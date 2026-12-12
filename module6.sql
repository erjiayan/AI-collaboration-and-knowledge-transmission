-- Module 6: Collaboration expertise and longitudinal disciplinary composition
-- GoogleSQL; requires original fig4 and fig1 tables.

-- R3.0A: Collaboration table provenance and quality control.
WITH focal AS (
 SELECT COUNT(*) AS n_rows, COUNT(DISTINCT focal_openalex_id) AS n_papers,
 COUNT(DISTINCT focal_first_author_id) AS n_authors, MIN(accepted_date) AS min_date, MAX(accepted_date) AS max_date
 FROM `aiwriting-488923.redo.fig4_focal_papers`
), collaboration AS (
 SELECT COUNT(*) AS n_rows, COUNT(DISTINCT focal_openalex_id) AS n_papers,
 COUNT(DISTINCT focal_first_author_id) AS n_authors, MIN(accepted_date) AS min_date, MAX(accepted_date) AS max_date,
 COUNTIF(focal_first_author_id IS NULL) AS missing_author, COUNTIF(ai_score IS NULL) AS missing_ai,
 COUNTIF(subfield_id IS NULL) AS missing_subfield, COUNTIF(field_id IS NULL) AS missing_field,
 COUNTIF(n_coauthors IS NULL) AS missing_coauthors, COUNTIF(n_returning_collaborators IS NULL) AS missing_returning,
 COUNTIF(n_new_collaborators IS NULL) AS missing_new, COUNTIF(n_coauthors = 0) AS n_solo,
 COUNTIF(n_returning_collaborators = 0) AS n_zero_returning, COUNTIF(n_new_collaborators = 0) AS n_zero_new,
 COUNTIF(n_returning_collaborators + n_new_collaborators != n_coauthors) AS count_identity_violations,
 COUNTIF(n_returning_collaborators < 0 OR n_new_collaborators < 0 OR n_coauthors < 0) AS negative_counts,
 AVG(n_coauthors) AS mean_coauthors, AVG(n_returning_collaborators) AS mean_returning,
 AVG(n_new_collaborators) AS mean_new, AVG(ai_score) AS mean_ai
 FROM `aiwriting-488923.redo.fig4_collaboration_paper_final`
)
SELECT focal.n_rows AS focal_rows, focal.n_papers AS focal_papers, focal.n_authors AS focal_authors,
 focal.min_date AS focal_min_date, focal.max_date AS focal_max_date, collaboration.*
FROM focal CROSS JOIN collaboration;

-- R3.0B: Annual collaboration sample characteristics.
SELECT accepted_year, COUNT(*) AS n_papers, COUNT(DISTINCT focal_first_author_id) AS n_authors,
 COUNTIF(n_returning_collaborators IS NOT NULL AND n_new_collaborators IS NOT NULL) AS n_both_counts_observed,
 COUNTIF(n_coauthors = 0) AS n_solo,
 COUNTIF(n_coauthors = 0 AND (n_returning_collaborators IS NULL OR n_new_collaborators IS NULL)) AS n_solo_missing_counts,
 COUNTIF(n_coauthors > 0 AND (n_returning_collaborators IS NULL OR n_new_collaborators IS NULL)) AS n_collaborative_missing_counts,
 AVG(ai_score) AS mean_ai, AVG(n_coauthors) AS mean_coauthors,
 AVG(n_returning_collaborators) AS mean_returning, AVG(n_new_collaborators) AS mean_new,
 AVG(share_returning_collaborators) AS mean_returning_share
FROM `aiwriting-488923.redo.fig4_collaboration_paper_final`
GROUP BY accepted_year ORDER BY accepted_year;

-- R3.0C: Missing collaborator counts by solo authorship.
SELECT solo_authorship, COUNT(*) AS n_papers, COUNTIF(n_coauthors IS NULL) AS n_missing_coauthors,
 COUNTIF(n_returning_collaborators IS NULL) AS n_missing_returning,
 COUNTIF(n_new_collaborators IS NULL) AS n_missing_new
FROM `aiwriting-488923.redo.fig4_collaboration_paper_final`
GROUP BY solo_authorship;

/*==============================================================================
R3.6A — EXPERTISE COVERAGE BY COLLABORATOR TYPE
Corrected: derive accepted_year from accepted_date.
==============================================================================*/

SELECT

    EXTRACT(YEAR FROM accepted_date) AS accepted_year,

    returning_collaborator,

    COUNT(*) AS n_collaborator_rows,

    COUNT(DISTINCT focal_openalex_id)
        AS n_focal_papers,

    COUNT(DISTINCT focal_first_author_id)
        AS n_focal_authors,

    COUNT(field_jaccard)
        AS n_valid_field_jaccard,

    COUNT(subfield_jaccard)
        AS n_valid_subfield_jaccard,

    COUNT(collaborator_only_field_share)
        AS n_valid_field_complementarity,

    COUNT(collaborator_only_subfield_share)
        AS n_valid_subfield_complementarity,

    ROUND(
        100 * SAFE_DIVIDE(
            COUNT(field_jaccard), COUNT(*)
        ), 2
    ) AS field_overlap_coverage_pct,

    ROUND(
        100 * SAFE_DIVIDE(
            COUNT(subfield_jaccard), COUNT(*)
        ), 2
    ) AS subfield_overlap_coverage_pct,

    ROUND(AVG(field_jaccard), 5)
        AS mean_field_jaccard,

    ROUND(AVG(subfield_jaccard), 5)
        AS mean_subfield_jaccard,

    ROUND(AVG(collaborator_only_field_share), 5)
        AS mean_field_complementarity,

    ROUND(AVG(collaborator_only_subfield_share), 5)
        AS mean_subfield_complementarity

FROM
    `aiwriting-488923.redo.fig4_expertise_overlap`

GROUP BY
    accepted_year,
    returning_collaborator

ORDER BY
    accepted_year,
    returning_collaborator;

/*==============================================================================
R3.6B — PAPER-LEVEL WITHIN-TYPE EXPERTISE

Unit:
    Focal paper

Preserve:
    Returning versus new collaborator distinction
    Original Jaccard measures
    Original collaborator-only expertise shares

Missing expertise:
    Retain as NULL, never assign zero.

New revision table.
==============================================================================*/

CREATE OR REPLACE TABLE
    `aiwriting-488923.redo.rev_r3_expertise_paper`

CLUSTER BY
    accepted_year,
    subfield_id

AS

WITH expertise AS (

    SELECT

        focal_openalex_id,
        focal_first_author_id,

        /*--------------------------------------------------------------
        COLLABORATOR COUNTS AND OBSERVABILITY
        --------------------------------------------------------------*/

        COUNTIF(returning_collaborator)
            AS n_returning,

        COUNTIF(NOT returning_collaborator)
            AS n_new,

        COUNTIF(
            returning_collaborator
            AND field_jaccard IS NOT NULL
        ) AS n_returning_observed,

        COUNTIF(
            NOT returning_collaborator
            AND field_jaccard IS NOT NULL
        ) AS n_new_observed,

        /*--------------------------------------------------------------
        RETURNING COLLABORATOR EXPERTISE
        --------------------------------------------------------------*/

        AVG(IF(
            returning_collaborator,
            field_jaccard,
            NULL
        )) AS returning_field_jaccard,

        AVG(IF(
            returning_collaborator,
            subfield_jaccard,
            NULL
        )) AS returning_subfield_jaccard,

        AVG(IF(
            returning_collaborator,
            collaborator_only_field_share,
            NULL
        )) AS returning_field_complementarity,

        AVG(IF(
            returning_collaborator,
            collaborator_only_subfield_share,
            NULL
        )) AS returning_subfield_complementarity,

        /*--------------------------------------------------------------
        NEW COLLABORATOR EXPERTISE
        --------------------------------------------------------------*/

        AVG(IF(
            NOT returning_collaborator,
            field_jaccard,
            NULL
        )) AS new_field_jaccard,

        AVG(IF(
            NOT returning_collaborator,
            subfield_jaccard,
            NULL
        )) AS new_subfield_jaccard,

        AVG(IF(
            NOT returning_collaborator,
            collaborator_only_field_share,
            NULL
        )) AS new_field_complementarity,

        AVG(IF(
            NOT returning_collaborator,
            collaborator_only_subfield_share,
            NULL
        )) AS new_subfield_complementarity

    FROM
        `aiwriting-488923.redo.fig4_expertise_overlap`

    GROUP BY
        focal_openalex_id,
        focal_first_author_id

)

SELECT

    p.focal_openalex_id AS openalex_id,

    p.focal_first_author_id AS author_id,

    p.accepted_date,

    EXTRACT(YEAR FROM p.accepted_date)
        AS accepted_year,

    EXTRACT(YEAR FROM p.accepted_date) * 100
        + EXTRACT(MONTH FROM p.accepted_date)
        AS accepted_month_fe,

    p.ai_score,

    p.subfield_id,

    p.field_id,

    p.n_coauthors,

    p.solo_authorship,

    e.* EXCEPT (
        focal_openalex_id,
        focal_first_author_id
    ),

    SAFE_DIVIDE(
        e.n_returning_observed,
        e.n_returning
    ) AS share_returning_observed,

    SAFE_DIVIDE(
        e.n_new_observed,
        e.n_new
    ) AS share_new_observed

FROM
    `aiwriting-488923.redo.fig4_collaboration_paper_final` AS p

LEFT JOIN expertise AS e

    ON p.focal_openalex_id = e.focal_openalex_id

    AND p.focal_first_author_id = e.focal_first_author_id

WHERE

    p.focal_openalex_id IS NOT NULL

    AND p.focal_first_author_id IS NOT NULL

    AND p.ai_score IS NOT NULL

    AND p.subfield_id IS NOT NULL

    AND p.accepted_date IS NOT NULL;

/*==============================================================================
R3.6C — PAPER-LEVEL EXPERTISE QC
==============================================================================*/

SELECT

    CASE
        WHEN accepted_year >= 2023
            THEN '2023-2025'
        ELSE '2010-2022'
    END AS period,

    COUNT(*) AS n_rows,

    COUNT(DISTINCT openalex_id)
        AS n_unique_papers,

    COUNT(DISTINCT author_id)
        AS n_authors,

    COUNTIF(n_returning > 0)
        AS papers_with_returning,

    COUNTIF(n_new > 0)
        AS papers_with_new,

    COUNT(returning_field_jaccard)
        AS papers_valid_returning,

    COUNT(new_field_jaccard)
        AS papers_valid_new,

    COUNTIF(
        returning_field_jaccard IS NOT NULL
        AND new_field_jaccard IS NOT NULL
    ) AS papers_valid_both,

    COUNTIF(
        n_returning + n_new != n_coauthors
    ) AS count_identity_violations,

    COUNTIF(
        n_returning_observed > n_returning
        OR n_new_observed > n_new
    ) AS invalid_observed_counts,

    AVG(share_returning_observed)
        AS mean_returning_coverage,

    AVG(share_new_observed)
        AS mean_new_coverage,

    AVG(returning_field_jaccard)
        AS mean_returning_field_jaccard,

    AVG(new_field_jaccard)
        AS mean_new_field_jaccard,

    AVG(returning_subfield_jaccard)
        AS mean_returning_subfield_jaccard,

    AVG(new_subfield_jaccard)
        AS mean_new_subfield_jaccard,

    AVG(returning_field_complementarity)
        AS mean_returning_field_complementarity,

    AVG(new_field_complementarity)
        AS mean_new_field_complementarity,

    AVG(returning_subfield_complementarity)
        AS mean_returning_subfield_complementarity,

    AVG(new_subfield_complementarity)
        AS mean_new_subfield_complementarity

FROM
    `aiwriting-488923.redo.rev_r3_expertise_paper`

GROUP BY period

ORDER BY period;

/*==============================================================================
R3.6D.0 — EXPERTISE SAMPLE PROVENANCE
==============================================================================*/

SELECT

    EXTRACT(YEAR FROM p.accepted_date)
        AS accepted_year,

    p.solo_authorship,

    COUNT(*) AS n_missing_from_expertise_table,

    COUNTIF(p.focal_first_author_id IS NULL)
        AS missing_author,

    COUNTIF(p.ai_score IS NULL)
        AS missing_ai,

    COUNTIF(p.subfield_id IS NULL)
        AS missing_subfield,

    COUNTIF(p.accepted_date IS NULL)
        AS missing_date

FROM
    `aiwriting-488923.redo.fig4_collaboration_paper_final` AS p

LEFT JOIN
    `aiwriting-488923.redo.rev_r3_expertise_paper` AS e

    ON p.focal_openalex_id = e.openalex_id

WHERE
    e.openalex_id IS NULL

GROUP BY
    accepted_year,
    p.solo_authorship

ORDER BY
    accepted_year,
    p.solo_authorship;

WITH source AS (
    SELECT
        focal_openalex_id AS paper_id
    FROM
        `aiwriting-488923.redo.fig4_collaboration_paper_final`
),

target AS (
    SELECT
        openalex_id AS paper_id
    FROM
        `aiwriting-488923.redo.rev_r3_expertise_paper`
)

SELECT
    (SELECT COUNT(*) FROM source)
        AS source_rows,

    (SELECT COUNT(DISTINCT paper_id) FROM source)
        AS source_unique_papers,

    (SELECT COUNT(*) FROM target)
        AS target_rows,

    (SELECT COUNT(DISTINCT paper_id) FROM target)
        AS target_unique_papers,

    (
        SELECT COUNT(DISTINCT s.paper_id)
        FROM source s
        INNER JOIN target t USING (paper_id)
    ) AS matched_papers,

    (
        SELECT COUNT(DISTINCT s.paper_id)
        FROM source s
        LEFT JOIN target t USING (paper_id)
        WHERE t.paper_id IS NULL
    ) AS source_only_papers,

    (
        SELECT COUNT(DISTINCT t.paper_id)
        FROM target t
        LEFT JOIN source s USING (paper_id)
        WHERE s.paper_id IS NULL
    ) AS target_only_papers;

/*==============================================================================
R3.7E — PRETREATMENT DISCIPLINARY COMPOSITION

New revision diagnostic.

Preserve original longitudinal treatment assignments,
analytical population, and entropy-balancing weights.

Use only historical disciplinary information.
==============================================================================*/

SELECT

    author_id AS focal_first_author_id,

    field_id,

    COUNT(DISTINCT openalex_id) AS n_pre_papers

FROM
    `aiwriting-488923.redo.fig1_paper`

WHERE

    accepted_date >= DATE '2021-01-01'

    AND accepted_date < DATE '2022-10-01'

    AND author_id IS NOT NULL

    AND field_id IS NOT NULL

GROUP BY

    focal_first_author_id,
    field_id;

