# Databricks notebook source
# MAGIC %md
# MAGIC # 00 - Mise en place
# MAGIC Ce notebook prépare l'espace de rangement des données : le catalogue `emploi` et ses 3 schémas.
# MAGIC - **bronze** : les offres brutes, telles que reçues de l'API
# MAGIC - **silver** : les offres nettoyées
# MAGIC - **gold** : les tables prêtes pour les analyses et Genie
# MAGIC
# MAGIC Tu peux le relancer sans risque : il ne crée que ce qui manque.

# COMMAND ----------

CATALOGUE = "emploi"

spark.sql(f"CREATE CATALOG IF NOT EXISTS {CATALOGUE}")
for schema in ["bronze", "silver", "gold"]:
    spark.sql(f"CREATE SCHEMA IF NOT EXISTS {CATALOGUE}.{schema}")

# COMMAND ----------

# Vérification : on affiche les schémas du catalogue
display(spark.sql(f"SHOW SCHEMAS IN {CATALOGUE}"))
