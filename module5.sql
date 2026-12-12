-- Module 5: Temporal and disciplinary characterization
-- GoogleSQL; run after original modules. Set default project to aiwriting-488923.
/*==============================================================================
R1.1 — REVISION PAPER-LEVEL ANALYTICAL TABLE

Grain:
    One row per OpenAlex paper.

Purpose:
    Temporal and disciplinary characterization
    of AI writing style.

No author-panel restrictions.
No citation-window restrictions.
No authorship-truncation restrictions.
==============================================================================*/

ASSERT (
    SELECT COUNT(*) = COUNT(DISTINCT openalex_id)
    FROM `redo.ai_papers_master`
) AS 'Master table contains duplicate or missing paper IDs';

CREATE OR REPLACE TABLE `redo.rev_r1_paper`

PARTITION BY DATE_TRUNC(accepted_date, YEAR)

CLUSTER BY
    field_id,
    subfield_id,
    source_id

AS

SELECT

    /* Identifiers */

    openalex_id,
    article_pmc,

    /* Acceptance timing */

    accepted_date,
    accepted_year,
    accepted_quarter,
    accepted_quarter_date,
    accepted_month_date,
    accepted_year_quarter,
    ai_era,

    /* More detailed descriptive periods */

    CASE
        WHEN accepted_date < DATE '2019-01-01'
            THEN '2010-2018'

        WHEN accepted_date < DATE '2022-10-01'
            THEN '2019-2022Q3'

        WHEN accepted_date < DATE '2023-07-01'
            THEN '2022Q4-2023Q2'

        WHEN accepted_date < DATE '2024-01-01'
            THEN '2023Q3-Q4'

        WHEN accepted_date < DATE '2025-01-01'
            THEN '2024'

        ELSE '2025'

    END AS period,

    CASE
        WHEN accepted_date < DATE '2019-01-01'
            THEN 1
        WHEN accepted_date < DATE '2022-10-01'
            THEN 2
        WHEN accepted_date < DATE '2023-07-01'
            THEN 3
        WHEN accepted_date < DATE '2024-01-01'
            THEN 4
        WHEN accepted_date < DATE '2025-01-01'
            THEN 5
        ELSE 6
    END AS period_order,

    /* AI writing style */

    CAST(ai_score AS FLOAT64) AS ai_score,

    n_ai_sentences,

    CASE
        WHEN n_ai_sentences > 0
        THEN LN(CAST(n_ai_sentences AS FLOAT64))
        ELSE NULL
    END AS ln_text_sentences,

    /* Scientific discipline */

    domain_id,
    domain_name,

    field_id,
    field_name,

    subfield_id,
    subfield_name,

    topic_id,

    /* Journal */

    source_id,
    source_name,

    /* Paper type */

    work_type,
    is_article,
    is_review,

    /* Team size */

    CASE
        WHEN authors_count >= 1
        THEN authors_count
        ELSE NULL
    END AS authors_count,

    CASE
        WHEN authors_count >= 1
        THEN LN(CAST(authors_count AS FLOAT64))
        ELSE NULL
    END AS ln_authors,

    /* Author information */

    first_author_id,
    first_author_country,

    /* Metadata availability */

    field_id IS NOT NULL AS has_field,

    subfield_id IS NOT NULL AS has_subfield,

    source_id IS NOT NULL AS has_source,

    COALESCE(authors_count >= 1, FALSE)
        AS has_valid_team_size,

    COALESCE(n_ai_sentences > 0, FALSE)
        AS has_valid_text_length

FROM `redo.ai_papers_master`

WHERE
    accepted_date BETWEEN
        DATE '2010-01-01' AND DATE '2025-12-31'

    AND ai_score BETWEEN 0 AND 1

    AND NOT IS_NAN(CAST(ai_score AS FLOAT64))

    AND NOT IS_INF(CAST(ai_score AS FLOAT64));

/*==============================================================================
R1A — QUARTERLY AI WRITING STYLE DISTRIBUTIONS

Grain:
    Quarter x field
    Plus overall quarterly aggregates.

All valid-score papers are included.
==============================================================================*/

CREATE OR REPLACE TABLE `redo.rev_r1a_quarterly`

AS

SELECT

    accepted_quarter_date,

    EXTRACT(YEAR FROM accepted_quarter_date)
        AS accepted_year,

    EXTRACT(QUARTER FROM accepted_quarter_date)
        AS accepted_quarter,

    CASE
        WHEN GROUPING(field_id) = 1
            THEN 'overall'
        ELSE 'field'
    END AS aggregation_level,

    field_id,

    CASE
        WHEN GROUPING(field_id) = 1
            THEN 'All fields'
        WHEN field_id IS NULL
            THEN 'Unclassified'
        ELSE ANY_VALUE(field_name)
    END AS field_name,

    /* Sample size */

    COUNT(*) AS n_papers,

    /* AI score distribution */

    AVG(ai_score) AS mean_ai_score,

    STDDEV_SAMP(ai_score) AS sd_ai_score,

    APPROX_QUANTILES(ai_score, 100)[OFFSET(25)]
        AS p25_ai_score,

    APPROX_QUANTILES(ai_score, 100)[OFFSET(50)]
        AS p50_ai_score,

    APPROX_QUANTILES(ai_score, 100)[OFFSET(75)]
        AS p75_ai_score,

    APPROX_QUANTILES(ai_score, 100)[OFFSET(90)]
        AS p90_ai_score,

    APPROX_QUANTILES(ai_score, 100)[OFFSET(95)]
        AS p95_ai_score,

    /* Score prevalence */

    AVG(IF(ai_score = 0, 1.0, 0.0))
        AS share_score_zero,

    AVG(IF(ai_score > 0, 1.0, 0.0))
        AS share_score_positive,

    AVG(IF(ai_score >= 0.10, 1.0, 0.0))
        AS share_score_ge_010,

    AVG(IF(ai_score >= 0.20, 1.0, 0.0))
        AS share_score_ge_020,

    AVG(IF(ai_score >= 0.50, 1.0, 0.0))
        AS share_score_ge_050,

    AVG(IF(ai_score >= 0.80, 1.0, 0.0))
        AS share_score_ge_080,

    /* Positive-score intensity */

    AVG(IF(ai_score > 0, ai_score, NULL))
        AS mean_positive_score,

    /* Text length */

    COUNTIF(has_valid_text_length)
        AS n_valid_text_length,

    AVG(IF(has_valid_text_length, n_ai_sentences, NULL))
        AS mean_text_sentences,

    APPROX_QUANTILES(
        IF(has_valid_text_length, n_ai_sentences, NULL),
        100
    )[OFFSET(50)] AS median_text_sentences,

    /* Team size */

    COUNT(authors_count) AS n_valid_team_size,

    AVG(authors_count) AS mean_team_size,

    APPROX_QUANTILES(
        authors_count, 100
    )[OFFSET(50)] AS median_team_size,

    /* Paper type */

    AVG(IF(is_review, 1.0, 0.0))
        AS share_review

FROM `redo.rev_r1_paper`

GROUP BY GROUPING SETS (
    (accepted_quarter_date),
    (accepted_quarter_date, field_id)
);

/*==============================================================================
R1B — PRE-AI DISCIPLINARY BASELINES

Baseline:
    2019-01-01 through 2022-09-30

Grain:
    Field
    Field x subfield

These historical benchmarks remain fixed
throughout subsequent post-AI analyses.
==============================================================================*/

CREATE OR REPLACE TABLE `redo.rev_r1b_baseline`

AS

SELECT

    CASE
        WHEN GROUPING(subfield_id) = 1
            THEN 'field'
        ELSE 'subfield'
    END AS aggregation_level,

    field_id,

    ANY_VALUE(field_name) AS field_name,

    subfield_id,

    CASE
        WHEN GROUPING(subfield_id) = 1
            THEN NULL
        ELSE ANY_VALUE(subfield_name)
    END AS subfield_name,

    COUNT(*) AS n_papers,

    /* Historical linguistic baseline */

    AVG(ai_score) AS baseline_mean_ai_score,

    STDDEV_SAMP(ai_score) AS baseline_sd_ai_score,

    APPROX_QUANTILES(
        ai_score, 100
    )[OFFSET(50)] AS baseline_median_ai_score,

    APPROX_QUANTILES(
        ai_score, 100
    )[OFFSET(90)] AS baseline_p90_ai_score,

    AVG(IF(ai_score = 0, 1.0, 0.0))
        AS baseline_share_zero,

    AVG(IF(ai_score >= 0.20, 1.0, 0.0))
        AS baseline_share_ge_020,

    /* Historical team-size norms */

    COUNT(authors_count) AS n_team_papers,

    AVG(authors_count) AS baseline_mean_team_size,

    AVG(ln_authors) AS baseline_mean_ln_authors,

    STDDEV_SAMP(ln_authors)
        AS baseline_sd_ln_authors,

    APPROX_QUANTILES(
        authors_count, 100
    )[OFFSET(25)] AS baseline_p25_team_size,

    APPROX_QUANTILES(
        authors_count, 100
    )[OFFSET(50)] AS baseline_p50_team_size,

    APPROX_QUANTILES(
        authors_count, 100
    )[OFFSET(75)] AS baseline_p75_team_size,

    APPROX_QUANTILES(
        authors_count, 100
    )[OFFSET(90)] AS baseline_p90_team_size,

    AVG(
        IF(
            authors_count IS NULL,
            NULL,
            IF(authors_count = 1, 1.0, 0.0)
        )
    ) AS baseline_share_single_author,

    AVG(
        IF(
            authors_count IS NULL,
            NULL,
            IF(authors_count BETWEEN 1 AND 5, 1.0, 0.0)
        )
    ) AS baseline_share_team_1_5,

    AVG(
        IF(
            authors_count IS NULL,
            NULL,
            IF(authors_count BETWEEN 8 AND 12, 1.0, 0.0)
        )
    ) AS baseline_share_team_8_12,

    AVG(
        IF(
            authors_count IS NULL,
            NULL,
            IF(authors_count >= 20, 1.0, 0.0)
        )
    ) AS baseline_share_team_20plus,

    /* Historical text-length norms */

    AVG(
        IF(has_valid_text_length, n_ai_sentences, NULL)
    ) AS baseline_mean_text_sentences,

    APPROX_QUANTILES(
        IF(has_valid_text_length, n_ai_sentences, NULL),
        100
    )[OFFSET(50)] AS baseline_median_text_sentences

FROM `redo.rev_r1_paper`

WHERE
    accepted_date BETWEEN
        DATE '2019-01-01' AND DATE '2022-09-30'

    AND field_id IS NOT NULL

GROUP BY GROUPING SETS (
    (field_id),
    (field_id, subfield_id)
)

HAVING
    GROUPING(subfield_id) = 1
    OR subfield_id IS NOT NULL;

/*==============================================================================
R1C — AI SCORE DISTRIBUTIONS ACROSS PERIODS

Grain:
    Period x field
    Plus overall period aggregates.
==============================================================================*/

CREATE OR REPLACE TABLE `redo.rev_r1c_period`

AS

SELECT

    period,
    period_order,

    CASE
        WHEN GROUPING(field_id) = 1
            THEN 'overall'
        ELSE 'field'
    END AS aggregation_level,

    field_id,

    CASE
        WHEN GROUPING(field_id) = 1
            THEN 'All fields'
        WHEN field_id IS NULL
            THEN 'Unclassified'
        ELSE ANY_VALUE(field_name)
    END AS field_name,

    COUNT(*) AS n_papers,

    AVG(ai_score) AS mean_ai_score,

    STDDEV_SAMP(ai_score) AS sd_ai_score,

    APPROX_QUANTILES(
        ai_score, 100
    )[OFFSET(25)] AS p25_ai_score,

    APPROX_QUANTILES(
        ai_score, 100
    )[OFFSET(50)] AS p50_ai_score,

    APPROX_QUANTILES(
        ai_score, 100
    )[OFFSET(75)] AS p75_ai_score,

    APPROX_QUANTILES(
        ai_score, 100
    )[OFFSET(90)] AS p90_ai_score,

    APPROX_QUANTILES(
        ai_score, 100
    )[OFFSET(95)] AS p95_ai_score,

    AVG(IF(ai_score = 0, 1.0, 0.0))
        AS share_zero,

    AVG(IF(ai_score >= 0.10, 1.0, 0.0))
        AS share_ge_010,

    AVG(IF(ai_score >= 0.20, 1.0, 0.0))
        AS share_ge_020,

    AVG(IF(ai_score >= 0.50, 1.0, 0.0))
        AS share_ge_050,

    AVG(IF(ai_score >= 0.80, 1.0, 0.0))
        AS share_ge_080,

    AVG(IF(ai_score > 0, ai_score, NULL))
        AS mean_positive_score,

    AVG(authors_count) AS mean_team_size,

    AVG(
        IF(has_valid_text_length, n_ai_sentences, NULL)
    ) AS mean_text_sentences,

    APPROX_QUANTILES(
        IF(has_valid_text_length, n_ai_sentences, NULL),
        100
    )[OFFSET(50)] AS median_text_sentences

FROM `redo.rev_r1_paper`

GROUP BY GROUPING SETS (
    (period, period_order),
    (period, period_order, field_id)
);

/*==============================================================================
R1D.1 — FIXED SUBFIELD COMPOSITION

Primary standardization period:
    2019Q1 through 2025Q4

Fixed weights:
    2019Q1 through 2022Q3

Balanced subfields:
    At least 30 papers in every quarter.

The same balanced subfield universe is used
for raw and standardized comparisons.
==============================================================================*/

BEGIN
DECLARE min_cell_size INT64 DEFAULT 30;

DECLARE start_quarter DATE DEFAULT DATE '2019-01-01';

DECLARE end_quarter DATE DEFAULT DATE '2025-10-01';

DECLARE n_expected_quarters INT64 DEFAULT
    DATE_DIFF(end_quarter, start_quarter, QUARTER) + 1;

/* Quarterly subfield cells */

CREATE OR REPLACE TABLE `redo.rev_r1d_subfield_cells`

AS

SELECT

    accepted_quarter_date,
    subfield_id,

    ANY_VALUE(subfield_name) AS subfield_name,

    COUNT(*) AS n_papers,

    AVG(ai_score) AS mean_ai_score

FROM `redo.rev_r1_paper`

WHERE
    accepted_quarter_date BETWEEN
        start_quarter AND end_quarter

    AND subfield_id IS NOT NULL

GROUP BY
    accepted_quarter_date,
    subfield_id;

/* Balanced subfield universe */

CREATE TEMP TABLE balanced_subfields AS

SELECT
    subfield_id

FROM `redo.rev_r1d_subfield_cells`

GROUP BY subfield_id

HAVING
    COUNT(*) = n_expected_quarters
    AND MIN(n_papers) >= min_cell_size;

/* Frozen historical weights */

CREATE OR REPLACE TABLE `redo.rev_r1d_subfield_weights`

AS

WITH baseline AS (

    SELECT
        c.subfield_id,

        ANY_VALUE(c.subfield_name) AS subfield_name,

        SUM(c.n_papers) AS baseline_n_papers

    FROM `redo.rev_r1d_subfield_cells` AS c

    INNER JOIN balanced_subfields AS b
        USING (subfield_id)

    WHERE
        c.accepted_quarter_date
            < DATE '2022-10-01'

    GROUP BY c.subfield_id

)

SELECT

    *,

    SAFE_DIVIDE(
        baseline_n_papers,
        SUM(baseline_n_papers) OVER ()
    ) AS baseline_weight

FROM baseline;

/* Raw and standardized trajectories */

CREATE OR REPLACE TABLE `redo.rev_r1d_subfield_adjusted`

AS

WITH adjusted AS (

    SELECT

        c.accepted_quarter_date,

        COUNT(*) AS n_balanced_subfields,

        SUM(c.n_papers) AS n_balanced_papers,

        SAFE_DIVIDE(
            SUM(c.mean_ai_score * c.n_papers),
            SUM(c.n_papers)
        ) AS mean_score_balanced_raw,

        SAFE_DIVIDE(
            SUM(c.mean_ai_score * w.baseline_weight),
            SUM(w.baseline_weight)
        ) AS mean_score_fixed_subfield,

        SUM(w.baseline_weight) AS weight_sum

    FROM `redo.rev_r1d_subfield_cells` AS c

    INNER JOIN `redo.rev_r1d_subfield_weights` AS w
        USING (subfield_id)

    GROUP BY c.accepted_quarter_date

)

SELECT

    a.*,

    q.n_papers AS n_full_corpus,

    q.mean_ai_score AS mean_score_full_raw,

    SAFE_DIVIDE(
        a.n_balanced_papers,
        q.n_papers
    ) AS share_corpus_retained,

    a.mean_score_balanced_raw
        - a.mean_score_fixed_subfield
        AS composition_difference

FROM adjusted AS a

INNER JOIN `redo.rev_r1a_quarterly` AS q
    USING (accepted_quarter_date)

WHERE q.aggregation_level = 'overall';
END;

/*==============================================================================
R1D.2 — FIXED JOURNAL COMPOSITION

Balanced journals:
    At least 20 papers in every quarter
    from 2019Q1 through 2025Q4.

Weights:
    Journal publication shares during
    2019Q1 through 2022Q3.
==============================================================================*/

BEGIN
DECLARE min_cell_size INT64 DEFAULT 20;

DECLARE start_quarter DATE DEFAULT DATE '2019-01-01';

DECLARE end_quarter DATE DEFAULT DATE '2025-10-01';

DECLARE n_expected_quarters INT64 DEFAULT
    DATE_DIFF(end_quarter, start_quarter, QUARTER) + 1;

/* Quarterly journal cells */

CREATE OR REPLACE TABLE `redo.rev_r1d_journal_cells`

AS

SELECT

    accepted_quarter_date,
    source_id,

    ANY_VALUE(source_name) AS source_name,

    COUNT(*) AS n_papers,

    AVG(ai_score) AS mean_ai_score

FROM `redo.rev_r1_paper`

WHERE
    accepted_quarter_date BETWEEN
        start_quarter AND end_quarter

    AND source_id IS NOT NULL

GROUP BY
    accepted_quarter_date,
    source_id;

/* Balanced journal universe */

CREATE TEMP TABLE balanced_journals AS

SELECT
    source_id

FROM `redo.rev_r1d_journal_cells`

GROUP BY source_id

HAVING
    COUNT(*) = n_expected_quarters
    AND MIN(n_papers) >= min_cell_size;

/* Fixed baseline weights */

CREATE OR REPLACE TABLE `redo.rev_r1d_journal_weights`

AS

WITH baseline AS (

    SELECT

        c.source_id,

        ANY_VALUE(c.source_name) AS source_name,

        SUM(c.n_papers) AS baseline_n_papers

    FROM `redo.rev_r1d_journal_cells` AS c

    INNER JOIN balanced_journals AS b
        USING (source_id)

    WHERE
        c.accepted_quarter_date
            < DATE '2022-10-01'

    GROUP BY c.source_id

)

SELECT

    *,

    SAFE_DIVIDE(
        baseline_n_papers,
        SUM(baseline_n_papers) OVER ()
    ) AS baseline_weight

FROM baseline;

/* Standardized journal trajectories */

CREATE OR REPLACE TABLE `redo.rev_r1d_journal_adjusted`

AS

WITH adjusted AS (

    SELECT

        c.accepted_quarter_date,

        COUNT(*) AS n_balanced_journals,

        SUM(c.n_papers) AS n_balanced_papers,

        SAFE_DIVIDE(
            SUM(c.mean_ai_score * c.n_papers),
            SUM(c.n_papers)
        ) AS mean_score_balanced_raw,

        SAFE_DIVIDE(
            SUM(c.mean_ai_score * w.baseline_weight),
            SUM(w.baseline_weight)
        ) AS mean_score_fixed_journal,

        SUM(w.baseline_weight) AS weight_sum

    FROM `redo.rev_r1d_journal_cells` AS c

    INNER JOIN `redo.rev_r1d_journal_weights` AS w
        USING (source_id)

    GROUP BY c.accepted_quarter_date

)

SELECT

    a.*,

    q.n_papers AS n_full_corpus,

    q.mean_ai_score AS mean_score_full_raw,

    SAFE_DIVIDE(
        a.n_balanced_papers,
        q.n_papers
    ) AS share_corpus_retained,

    a.mean_score_balanced_raw
        - a.mean_score_fixed_journal
        AS composition_difference

FROM adjusted AS a

INNER JOIN `redo.rev_r1a_quarterly` AS q
    USING (accepted_quarter_date)

WHERE q.aggregation_level = 'overall';
END;

SELECT

    s.accepted_quarter_date,

    ROUND(s.mean_score_full_raw, 5)
        AS full_corpus_mean,

    ROUND(s.mean_score_balanced_raw, 5)
        AS balanced_subfield_raw,

    ROUND(s.mean_score_fixed_subfield, 5)
        AS fixed_subfield_mean,

    ROUND(j.mean_score_balanced_raw, 5)
        AS balanced_journal_raw,

    ROUND(j.mean_score_fixed_journal, 5)
        AS fixed_journal_mean,

    s.n_balanced_subfields,

    j.n_balanced_journals,

    ROUND(100 * s.share_corpus_retained, 2)
        AS subfield_coverage_pct,

    ROUND(100 * j.share_corpus_retained, 2)
        AS journal_coverage_pct,

    ROUND(s.weight_sum, 8)
        AS subfield_weight_sum,

    ROUND(j.weight_sum, 8)
        AS journal_weight_sum

FROM `redo.rev_r1d_subfield_adjusted` AS s

INNER JOIN `redo.rev_r1d_journal_adjusted` AS j
    USING (accepted_quarter_date)

ORDER BY accepted_quarter_date;

/*==============================================================================
R1E — AI SCORE BY SCORED TEXT LENGTH

Purpose:
    Assess whether temporal score changes are
    concentrated among shorter or longer texts.

No arbitrary exclusion of short texts.
==============================================================================*/

CREATE OR REPLACE TABLE `redo.rev_r1e_text_length`

AS

WITH paper AS (

    SELECT

        period,
        period_order,
        ai_score,

        CASE

            WHEN NOT has_valid_text_length
                THEN 'Missing or invalid'

            WHEN n_ai_sentences < 25
                THEN '1-24'

            WHEN n_ai_sentences < 50
                THEN '25-49'

            WHEN n_ai_sentences < 100
                THEN '50-99'

            WHEN n_ai_sentences < 200
                THEN '100-199'

            ELSE '200+'

        END AS text_length_bin

    FROM `redo.rev_r1_paper`

)

SELECT

    period,
    period_order,
    text_length_bin,

    COUNT(*) AS n_papers,

    AVG(ai_score) AS mean_ai_score,

    STDDEV_SAMP(ai_score) AS sd_ai_score,

    APPROX_QUANTILES(
        ai_score, 100
    )[OFFSET(50)] AS median_ai_score,

    APPROX_QUANTILES(
        ai_score, 100
    )[OFFSET(90)] AS p90_ai_score,

    AVG(IF(ai_score = 0, 1.0, 0.0))
        AS share_zero,

    AVG(IF(ai_score >= 0.20, 1.0, 0.0))
        AS share_ge_020

FROM paper

GROUP BY
    period,
    period_order,
    text_length_bin;

SELECT
    period,
    text_length_bin,
    n_papers,
    ROUND(mean_ai_score, 5) AS mean_score,
    ROUND(sd_ai_score, 5) AS sd_score,
    ROUND(p90_ai_score, 5) AS p90_score,
    ROUND(100 * share_zero, 2) AS pct_zero,
    ROUND(100 * share_ge_020, 2) AS pct_ge_020

FROM `redo.rev_r1e_text_length`

ORDER BY
    period_order,

    CASE text_length_bin
        WHEN '1-24' THEN 1
        WHEN '25-49' THEN 2
        WHEN '50-99' THEN 3
        WHEN '100-199' THEN 4
        WHEN '200+' THEN 5
        ELSE 6
    END;
