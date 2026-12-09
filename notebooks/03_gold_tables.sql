-- Databricks notebook source
-- MAGIC %md
-- MAGIC # 03 - Tables métier (couche gold)
-- MAGIC On part de `emploi.silver.offres` et on crée des tables prêtes à répondre à des questions :
-- MAGIC - `gold.offres` : une ligne par offre, avec des descriptions de colonnes (utile pour Genie)
-- MAGIC - `gold.offres_par_region` : combien d'offres, part de CDI et salaire moyen par région
-- MAGIC - `gold.top_recruteurs` : les entreprises qui publient le plus d'offres
-- MAGIC - `gold.offres_par_jour` : l'évolution du nombre d'offres publiées
-- MAGIC
-- MAGIC Tout est reconstruit à chaque lancement : tu peux le relancer sans risque.

-- COMMAND ----------

-- 1) Table détaillée, une ligne par offre
CREATE OR REPLACE TABLE emploi.gold.offres
COMMENT 'Offres d''emploi en France issues de l''API Adzuna, une ligne par offre'
AS SELECT id, titre, entreprise, region, departement, categorie, type_contrat,
          temps_travail, salaire_moyen, jour_publication, url
   FROM emploi.silver.offres;

-- On documente chaque colonne (Genie s'en sert pour comprendre les données)
ALTER TABLE emploi.gold.offres ALTER COLUMN id               COMMENT 'Identifiant unique de l''offre chez Adzuna';
ALTER TABLE emploi.gold.offres ALTER COLUMN titre            COMMENT 'Intitulé du poste';
ALTER TABLE emploi.gold.offres ALTER COLUMN entreprise       COMMENT 'Entreprise qui recrute';
ALTER TABLE emploi.gold.offres ALTER COLUMN region           COMMENT 'Région française du poste';
ALTER TABLE emploi.gold.offres ALTER COLUMN departement      COMMENT 'Département ou grande ville du poste';
ALTER TABLE emploi.gold.offres ALTER COLUMN categorie        COMMENT 'Catégorie métier selon Adzuna';
ALTER TABLE emploi.gold.offres ALTER COLUMN type_contrat     COMMENT 'CDI, CDD / mission ou Non précisé';
ALTER TABLE emploi.gold.offres ALTER COLUMN temps_travail    COMMENT 'Temps plein, Temps partiel ou Non précisé';
ALTER TABLE emploi.gold.offres ALTER COLUMN salaire_moyen    COMMENT 'Salaire annuel brut moyen en euros (souvent non renseigné)';
ALTER TABLE emploi.gold.offres ALTER COLUMN jour_publication COMMENT 'Date de publication de l''offre';
ALTER TABLE emploi.gold.offres ALTER COLUMN url              COMMENT 'Lien vers l''offre';

-- COMMAND ----------

-- 2) Indicateurs par région
CREATE OR REPLACE TABLE emploi.gold.offres_par_region
COMMENT 'Nombre d''offres, part de CDI et salaire moyen par région'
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

-- 3) Les entreprises qui recrutent le plus
CREATE OR REPLACE TABLE emploi.gold.top_recruteurs
COMMENT 'Entreprises classées par nombre d''offres publiées'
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

-- 4) Évolution dans le temps
CREATE OR REPLACE TABLE emploi.gold.offres_par_jour
COMMENT 'Nombre d''offres publiées par jour'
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

-- Vérification : les régions qui recrutent le plus
SELECT * FROM emploi.gold.offres_par_region LIMIT 10;

-- COMMAND ----------

-- Vérification : le top 10 des recruteurs
SELECT * FROM emploi.gold.top_recruteurs LIMIT 10;
