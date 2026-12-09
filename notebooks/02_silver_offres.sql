-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 02 - Nettoyer les offres (couche silver)
-- MAGIC On part de la table brute `emploi.bronze.offres_adzuna` et on crée `emploi.silver.offres`, une table propre :
-- MAGIC - textes sans espaces en trop
-- MAGIC - date de publication au bon format (date et heure)
-- MAGIC - lieu découpé en région et département
-- MAGIC - type de contrat et temps de travail traduits en français
-- MAGIC - salaires aberrants retirés, et un salaire moyen calculé
-- MAGIC
-- MAGIC La table est reconstruite entièrement à chaque lancement : tu peux le relancer sans risque.

-- COMMAND ----------

CREATE OR REPLACE TABLE emploi.silver.offres
COMMENT 'Offres d''emploi Adzuna nettoyées, une ligne par offre'
AS
WITH base AS (
  SELECT
    id,
    trim(titre)                                   AS titre,
    coalesce(nullif(trim(entreprise), ''), 'Non renseignée') AS entreprise,
    trim(lieu)                                    AS lieu,
    split(region, ', ')                           AS zones,   -- ex. [France, Île-de-France, Paris, Paris 9e]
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
  try_element_at(zones, 2) AS region,        -- 2e élément = région (NULL s'il n'existe pas)
  try_element_at(zones, 3) AS departement,   -- 3e élément = département (ou grande ville)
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
  -- On garde seulement les salaires annuels plausibles (entre 10 000 et 300 000 €)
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

-- Vérification 1 : un aperçu des offres propres
SELECT titre, entreprise, region, departement, type_contrat, salaire_moyen, jour_publication
FROM emploi.silver.offres
LIMIT 10;

-- COMMAND ----------

-- Vérification 2 : quelques chiffres de contrôle
SELECT
  count(*)                     AS nb_offres,
  count(DISTINCT id)           AS nb_offres_uniques,   -- doit être égal à nb_offres
  count(salaire_moyen)         AS nb_avec_salaire,
  count(region)                AS nb_avec_region
FROM emploi.silver.offres;
