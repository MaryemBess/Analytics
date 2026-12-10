# Data Job Market in France · Databricks

A data pipeline that collects data job postings published in France, cleans them, and makes them queryable **in plain language** with Databricks Genie.

> **Business question:** where are data jobs in France, who is hiring, on permanent or fixed-term contracts, and at what salary?

Sample Genie answer to "Which 5 regions publish the most job postings?": Île-de-France (117), Occitanie (18), Nouvelle-Aquitaine (17), Auvergne-Rhône-Alpes (15). Île-de-France alone accounts for 47% of the 250 postings.

## Tech stack

| | |
|---|---|
| Platform | Databricks Free Edition (serverless compute) |
| Storage | Delta tables, Unity Catalog (`emploi` catalog) |
| Languages | Python (API ingestion), SQL (transformations) |
| Source | [Adzuna API](https://developer.adzuna.com) |
| Consumption | Genie space (natural-language questions) |

## Architecture (medallion)

```
Adzuna API ──01_ingest_adzuna──▶ BRONZE ──02_silver_offres──▶ SILVER ──03_gold_tables──▶ GOLD ──▶ Genie
  (JSON)      (Python, MERGE)   raw postings    (SQL)       clean postings   (SQL)    4 business tables
     ▲
 secret scope "adzuna" (API key, never in the code)
```

| Layer | Table(s) | Role |
|---|---|---|
| Bronze | `emploi.bronze.offres_adzuna` | Raw postings, one row per posting, loaded with `MERGE` (no duplicates) |
| Silver | `emploi.silver.offres` | Typed dates, location split into region / département, contract types mapped, implausible salaries removed |
| Gold | `offres`, `offres_par_region`, `top_recruteurs`, `offres_par_jour` | Documented business tables (table and column comments) for analysis and Genie |

Table and column names are in French because the dataset covers the French job market (e.g. `offres` = postings, `entreprise` = company, `salaire_moyen` = average salary, CDI = permanent contract, CDD = fixed-term contract).

## Notebooks

| Order | Notebook | What it does |
|---|---|---|
| 1 | [`00_setup.py`](notebooks/00_setup.py) | Creates the `emploi` catalog and the `bronze`, `silver`, `gold` schemas |
| 2 | [`00b_adzuna_secret.py`](notebooks/00b_adzuna_secret.py) | Stores `app_id` / `app_key` in a secret scope (run once) |
| 3 | [`01_ingest_adzuna.py`](notebooks/01_ingest_adzuna.py) | Calls the API page by page and loads the bronze layer |
| 4 | [`02_silver_offres.sql`](notebooks/02_silver_offres.sql) | Cleans and standardizes the postings |
| 5 | [`03_gold_tables.sql`](notebooks/03_gold_tables.sql) | Builds the business tables |

All notebooks are **idempotent**: they can be re-run without creating duplicates or errors.

## How to run it

1. Create a [Databricks Free Edition](https://www.databricks.com/learn/free-edition) account and an [Adzuna](https://developer.adzuna.com) API key.
2. Import the `notebooks/` folder into your Databricks Workspace.
3. On **Serverless** compute, run `00_setup`, then `00b_adzuna_secret` (enter the key in the widgets at the top), then `01`, `02`, `03` in order.
4. Create a Genie space on the 4 `emploi.gold.*` tables.

## Best practices applied

- **Security**: API key kept in a secret scope and read with `dbutils.secrets.get`, never in plain text.
- **Data quality**: uniqueness check on postings, fault-tolerant functions (`try_element_at`, `try_to_timestamp`) for incomplete data.
- **Documentation**: comments on gold tables and columns, reused by Genie.
- **Reproducibility**: scripted setup, re-runnable transformations.

## Limitations and next steps

- 250 postings for the keyword "data": broaden the searches and schedule a daily Job to build a history.
- Only 43 of the 250 postings include a salary, so salary averages should be read with caution.
- Ideas: extract required skills (SQL, Python, Power BI…) from descriptions, add a dashboard, integrate the France Travail API if access is granted.

---
Data: job postings provided by [The Adzuna API](https://www.adzuna.fr).
