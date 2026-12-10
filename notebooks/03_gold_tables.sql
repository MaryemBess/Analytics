-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 03 - Business tables (gold layer)
-- MAGIC Builds tables from `emploi.silver.offres` that answer business questions:
-- MAGIC - `gold.offres`: one row per posting, with column descriptions (used by Genie)
-- MAGIC - `gold.offres_par_region`: postings, share of permanent contracts (CDI) and average salary by region
-- MAGIC - `gold.top_recruteurs`: companies ranked by number of postings
-- MAGIC - `gold.offres_par_jour`: number of postings published per day
-- MAGIC
-- MAGIC Everything is rebuilt on every run, so it is safe to re-run.

-- COMMAND ----------

-- 1) Detail table, one row per posting
CREATE OR REPLACE TABLE emploi.gold.offres
COMMENT 'Job postings in France from the Adzuna API, one row per posting'
AS SELECT id, titre, entreprise, region, departement, categorie, type_contrat,
          temps_travail, salaire_moyen, jour_publication, url
   FROM emploi.silver.offres;

-- Document every column (Genie uses these descriptions to understand the data)
ALTER TABLE emploi.gold.offres ALTER COLUMN id               COMMENT 'Unique posting ID at Adzuna';
ALTER TABLE emploi.gold.offres ALTER COLUMN titre            COMMENT 'Job title';
ALTER TABLE emploi.gold.offres ALTER COLUMN entreprise       COMMENT 'Hiring company';
ALTER TABLE emploi.gold.offres ALTER COLUMN region           COMMENT 'French region of the job';
ALTER TABLE emploi.gold.offres ALTER COLUMN departement      COMMENT 'French département or large city of the job';
ALTER TABLE emploi.gold.offres ALTER COLUMN categorie        COMMENT 'Job category according to Adzuna';
ALTER TABLE emploi.gold.offres ALTER COLUMN type_contrat     COMMENT 'Contract type: CDI (permanent), CDD / mission (fixed-term) or Non précisé (unknown)';
ALTER TABLE emploi.gold.offres ALTER COLUMN temps_travail    COMMENT 'Working time: Temps plein (full time), Temps partiel (part time) or Non précisé';
ALTER TABLE emploi.gold.offres ALTER COLUMN salaire_moyen    COMMENT 'Average gross annual salary in euros (often missing)';
ALTER TABLE emploi.gold.offres ALTER COLUMN jour_publication COMMENT 'Publication date of the posting';
ALTER TABLE emploi.gold.offres ALTER COLUMN url              COMMENT 'Link to the posting';

-- COMMAND ----------

-- 2) Indicators by region
CREATE OR REPLACE TABLE emploi.gold.offres_par_region
COMMENT 'Number of postings, share of permanent contracts (CDI) and average salary by region'
AS
SELECT
  coalesce(region, 'Non précisée')                                 AS region,
  count(*)                                                         AS nb_offres,
  round(100 * avg(CASE WHEN type_contrat = 'CDI' THEN 1 ELSE 0 END), 1) AS part_cdi_pct,
  round(avg(salaire_moyen))                                        AS salaire_moyen,
  count(salaire_moyen)                                             AS nb_offres_avec_salaire
FROM emploi.silver.offres
GROUP BY 1
ORDER BY nb_offres DESC;

-- COMMAND ----------

-- 3) Companies hiring the most
CREATE OR REPLACE TABLE emploi.gold.top_recruteurs
COMMENT 'Companies ranked by number of postings'
AS
SELECT
  entreprise,
  count(*)                    AS nb_offres,
  count(DISTINCT region)      AS nb_regions,
  round(avg(salaire_moyen))   AS salaire_moyen
FROM emploi.silver.offres
WHERE entreprise <> 'Non renseignée'
GROUP BY entreprise
ORDER BY nb_offres DESC;

-- COMMAND ----------

-- 4) Trend over time
CREATE OR REPLACE TABLE emploi.gold.offres_par_jour
COMMENT 'Number of postings published per day'
AS
SELECT
  jour_publication,
  count(*)                                              AS nb_offres,
  sum(CASE WHEN type_contrat = 'CDI' THEN 1 ELSE 0 END) AS nb_cdi
FROM emploi.silver.offres
WHERE jour_publication IS NOT NULL
GROUP BY jour_publication
ORDER BY jour_publication;

-- COMMAND ----------

-- Check: regions with the most postings
SELECT * FROM emploi.gold.offres_par_region LIMIT 10;

-- COMMAND ----------

-- Check: top 10 hiring companies
SELECT * FROM emploi.gold.top_recruteurs LIMIT 10;
