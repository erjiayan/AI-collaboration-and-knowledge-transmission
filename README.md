# AI-associated writing and scientific knowledge production

This repository contains the SQL and Python code supporting the manuscript's analyses of AI-associated writing, scientific collaboration, and the transmission and recombination of scientific knowledge. It includes the original data-construction modules and additional analyses conducted during manuscript revision.

## Repository contents

| File | Description |
| --- | --- |
| `module1`, `module2`, `module3`, `module3.0`, `module4`, `module4.1` | Original SQL modules for constructing the upstream analytical datasets. |
| `module5.sql` | Temporal and disciplinary characterization of AI-associated writing, historical baselines, fixed journal and subfield composition, and text-length sensitivity analyses. |
| `module6.sql` | Collaboration composition, returning and new collaborators, expertise overlap and complementarity, and pretreatment disciplinary composition. |
| `module7.sql` | Knowledge retention, direct reference reuse, selective retention, recombinational atypicality, and associated robustness and sample-accounting analyses. |
| `Scientific_AI_Reproducibility.ipynb` | Statistical estimation, robustness analyses, analytical population accounting, and generation of main and supplementary figures and tables. |
| `LICENSE` | Repository license. |

## Data and analytical scope

The analyses use scientific publications from PubMed Central linked to OpenAlex bibliographic metadata. The SQL modules construct analytical inputs using publication dates, authorship, disciplinary classifications, citation relationships, and precomputed AI-associated writing scores. The temporal characterization covers 2010–2025; individual analyses apply their own eligibility criteria, historical baselines, and citation follow-up windows.

The AI-associated writing score is a measure of linguistic characteristics, not direct observation of individual researchers' AI use. Estimated associations should not be interpreted as causal effects of AI adoption.

## Computational environment

Data construction uses Google BigQuery (GoogleSQL). Statistical analyses and visualization use Python in a Jupyter notebook, originally developed in Google Colab.

Principal Python dependencies:

```bash
pip install numpy pandas scipy statsmodels matplotlib google-cloud-bigquery google-cloud-bigquery-storage db-dtypes pyarrow jupyter
```

The notebook also uses standard-library modules and IPython display utilities. Some cells use Colab-specific file upload/download utilities and `/content/` paths; these need adaptation when running locally. Exact package versions have not been pinned in this repository.

## Execution workflow

1. Configure a Google Cloud project with BigQuery enabled, appropriate authentication, and permission to read source tables and create analytical tables. Review query costs before execution.
2. Obtain the upstream bibliographic inputs and precomputed writing scores required by the original SQL modules. Execute the original modules in dependency order (`module1` through `module4.1`), following their internal instructions.
3. Execute `module5.sql`, `module6.sql`, and `module7.sql` to construct the revision-specific analytical tables and produce sample-accounting and quality-control summaries. The scripts contain `CREATE OR REPLACE TABLE` statements; use a dedicated destination dataset to avoid overwriting existing results.
4. Open `Scientific_AI_Reproducibility.ipynb` and execute its sections in order, restoring any required intermediate datasets, saved estimation results, or figure-input archives when requested by the notebook.
5. Compare analytical sample counts, eligibility summaries, model estimates, and generated figures and tables with the manuscript and supplementary materials.

The revision scripts and notebook retain references to the original BigQuery project (`aiwriting-488923`) and dataset (`redo`). Users working in another environment must update project identifiers, dataset references, authentication, and local paths consistently. The unqualified project references in SQL must resolve to the intended project.

## Notebook organization

| Sections | Analysis |
| --- | --- |
| 1–3 | Team size, collaboration composition, and disciplinary heterogeneity |
| 4 | Collaborator expertise and longitudinal analyses |
| 5–6 | Knowledge retention, selective retention, and recombination |
| 7–8 | Temporal specificity, historical calibration, and joint social and intellectual associations |
| 9–10 | Main Figures 1–4 |
| 11–12 | Supplementary Figures S1–S12 |
| 13 | Supplementary tables and analytical population accounting |
| 14 | Supplementary Figures S13–S15 |

## Reproducibility and data access

This repository documents the analytical workflow, including substantive robustness checks and sample-construction procedures. The code alone is not a self-contained replication package: execution requires access to the upstream BigQuery tables, precomputed scores, and intermediate analytical inputs referenced in the notebook. Some figure-generation cells load previously exported CSV files or archives; other cells use cached Parquet files or estimation checkpoints. These inputs must be regenerated where construction code is available or supplied separately. The repository does not itself establish public access to the original BigQuery project or all required inputs.

The consolidated workflow has not been independently verified through a clean, end-to-end execution. Quality-control queries are retained to document sample provenance, missingness, eligibility, and consistency of analytical denominators.

## License

See [LICENSE](LICENSE) for the terms governing the repository code. Access to and reuse of underlying data remain subject to the applicable source-data terms.
