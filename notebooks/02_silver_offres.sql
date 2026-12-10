-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 02 - Clean the job postings (silver layer)
-- MAGIC Builds `emploi.silver.offres`, a clean table, from the raw `emploi.bronze.offres_adzuna` table:
-- MAGIC - extra whitespace trimmed
-- MAGIC - publication date cast to a proper timestamp
-- MAGIC - location split into region and département
-- MAGIC - contract type and working time mapped to French labels (CDI, CDD, Temps plein…)
-- MAGIC - implausible salaries removed, and an average salary computed
-- MAGIC
-- MAGIC The table is fully rebuilt on every run, so it is safe to re-run.

-- COMMAND ----------

CREATE OR REPLACE TABLE emploi.silver.offres
COMMENT 'Cleaned Adzuna job postings in France, one row per posting'
AS
WITH base AS (
  SELECT
    id,
    trim(titre)                                   AS titre,
    coalesce(nullif(trim(entreprise), ''), 'Non renseignée') AS entreprise,
    trim(lieu)                                    AS lieu,
    split(region, ', ')                           AS zones,   -- e.g. [France, Île-de-France, Paris, Paris 9e]
    trim(categorie)                               AS categorie,
    type_contrat,
    temps_travail,
    salaire_min,
    salaire_max,
    try_to_timestamp(date_publication)            AS date_publication,
    description,
    url,
    recherche_metier,
    date_ingestion
  FROM emploi.bronze.offres_adzuna
  WHERE id IS NOT NULL AND titre IS NOT NULL
)
SELECT
  id,
  titre,
  entreprise,
  lieu,
  try_element_at(zones, 2) AS region,        -- 2nd element = region (NULL if missing)
  try_element_at(zones, 3) AS departement,   -- 3rd element = département (or large city)
  categorie,
  CASE type_contrat
    WHEN 'permanent' THEN 'CDI'
    WHEN 'contract'  THEN 'CDD / mission'
    ELSE 'Non précisé'
  END AS type_contrat,
  CASE temps_travail
    WHEN 'full_time' THEN 'Temps plein'
    WHEN 'part_time' THEN 'Temps partiel'
    ELSE 'Non précisé'
  END AS temps_travail,
  -- Keep only plausible annual salaries (between €10,000 and €300,000)
  CASE WHEN salaire_min BETWEEN 10000 AND 300000 THEN salaire_min END AS salaire_min,
  CASE WHEN salaire_max BETWEEN 10000 AND 300000 THEN salaire_max END AS salaire_max,
  CASE WHEN salaire_min BETWEEN 10000 AND 300000 AND salaire_max BETWEEN 10000 AND 300000
       THEN round((salaire_min + salaire_max) / 2) END AS salaire_moyen,
  date_publication,
  to_date(date_publication) AS jour_publication,
  description,
  url,
  recherche_metier,
  date_ingestion
FROM base;

-- COMMAND ----------

-- Check 1: preview of the clean postings
SELECT titre, entreprise, region, departement, type_contrat, salaire_moyen, jour_publication
FROM emploi.silver.offres
LIMIT 10;

-- COMMAND ----------

-- Check 2: data quality counts
SELECT
  count(*)                     AS nb_offres,
  count(DISTINCT id)           AS nb_offres_uniques,   -- must equal nb_offres
  count(salaire_moyen)         AS nb_avec_salaire,
  count(region)                AS nb_avec_region
FROM emploi.silver.offres;
