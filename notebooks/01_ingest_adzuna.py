# Databricks notebook source
# MAGIC %md
# MAGIC # 01 - Récupérer les offres d'emploi (API Adzuna)
# MAGIC Ce notebook appelle l'API Adzuna, récupère des offres d'emploi en France
# MAGIC et les enregistre dans la table `emploi.bronze.offres_adzuna`.
# MAGIC
# MAGIC **Avant de lancer :** la clé doit être rangée avec le notebook `00b_cle_adzuna`.
# MAGIC Tu peux changer le métier recherché, le lieu et le nombre de pages dans les champs en haut.

# COMMAND ----------

# Champs à remplir en haut du notebook
dbutils.widgets.text("metier", "data", "1. Métier recherché")
dbutils.widgets.text("lieu", "France", "2. Lieu")
dbutils.widgets.text("nb_pages", "5", "3. Nombre de pages (50 offres/page)")

# La clé est lue dans le coffre de secrets (jamais écrite dans le code)
APP_ID = dbutils.secrets.get(scope="adzuna", key="app_id")
APP_KEY = dbutils.secrets.get(scope="adzuna", key="app_key")
METIER = dbutils.widgets.get("metier").strip()
LIEU = dbutils.widgets.get("lieu").strip()
NB_PAGES = int(dbutils.widgets.get("nb_pages"))

TABLE = "emploi.bronze.offres_adzuna"

# COMMAND ----------

# Appel de l'API, page par page
import time
import requests

URL = "https://api.adzuna.com/v1/api/jobs/fr/search/{page}"

offres = []
for page in range(1, NB_PAGES + 1):
    params = {
        "app_id": APP_ID,
        "app_key": APP_KEY,
        "results_per_page": 50,
        "what": METIER,
        "where": LIEU,
        "content-type": "application/json",
    }
    reponse = requests.get(URL.format(page=page), params=params, timeout=30)
    reponse.raise_for_status()  # arrête le notebook si l'API renvoie une erreur
    resultats = reponse.json().get("results", [])
    print(f"Page {page} : {len(resultats)} offres")
    if not resultats:
        break  # plus d'offres, on s'arrête
    offres.extend(resultats)
    time.sleep(1)  # petite pause pour respecter les limites de l'API

print(f"Total récupéré : {len(offres)} offres")

# COMMAND ----------

# On garde les champs utiles, dans un tableau simple
from datetime import datetime, timezone

def ligne(o):
    return {
        "id": str(o.get("id")),
        "titre": o.get("title"),
        "entreprise": (o.get("company") or {}).get("display_name"),
        "lieu": (o.get("location") or {}).get("display_name"),
        "region": ", ".join((o.get("location") or {}).get("area", [])),
        "categorie": (o.get("category") or {}).get("label"),
        "type_contrat": o.get("contract_type"),
        "temps_travail": o.get("contract_time"),
        "salaire_min": float(o["salary_min"]) if o.get("salary_min") is not None else None,
        "salaire_max": float(o["salary_max"]) if o.get("salary_max") is not None else None,
        "date_publication": o.get("created"),
        "description": o.get("description"),
        "url": o.get("redirect_url"),
        "recherche_metier": METIER,
        "date_ingestion": datetime.now(timezone.utc),
    }

schema = """id STRING, titre STRING, entreprise STRING, lieu STRING, region STRING,
categorie STRING, type_contrat STRING, temps_travail STRING,
salaire_min DOUBLE, salaire_max DOUBLE, date_publication STRING,
description STRING, url STRING, recherche_metier STRING, date_ingestion TIMESTAMP"""

df = spark.createDataFrame([ligne(o) for o in offres], schema=schema).dropDuplicates(["id"])
display(df.limit(10))

# COMMAND ----------

# Enregistrement dans la table bronze, sans créer de doublons
# (si une offre existe déjà, elle est mise à jour ; sinon elle est ajoutée)
df.limit(0).write.mode("ignore").saveAsTable(TABLE)  # crée la table vide la 1re fois
df.createOrReplaceTempView("nouvelles_offres")

spark.sql(f"""
MERGE INTO {TABLE} AS t
USING nouvelles_offres AS n
ON t.id = n.id
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *
""")

# COMMAND ----------

# Vérification : combien d'offres dans la table ?
display(spark.sql(f"SELECT COUNT(*) AS nb_offres FROM {TABLE}"))
