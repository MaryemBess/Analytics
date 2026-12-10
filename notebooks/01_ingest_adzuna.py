# Databricks notebook source
# MAGIC %md
# MAGIC # 01 - Ingest job postings from the Adzuna API (bronze layer)
# MAGIC Calls the Adzuna API, fetches job postings in France
# MAGIC and saves them to the `emploi.bronze.offres_adzuna` table.
# MAGIC
# MAGIC **Before running:** the API key must be stored with the `00b_adzuna_secret` notebook.
# MAGIC The search keyword, location and number of pages can be changed in the widgets at the top.
# MAGIC
# MAGIC Table and column names are in French because the dataset covers the French job market.

# COMMAND ----------

# Widgets at the top of the notebook
dbutils.widgets.text("keyword", "data", "1. Job keyword")
dbutils.widgets.text("location", "France", "2. Location")
dbutils.widgets.text("pages", "5", "3. Number of pages (50 postings/page)")

# The key is read from the secret scope (never written in the code)
APP_ID = dbutils.secrets.get(scope="adzuna", key="app_id")
APP_KEY = dbutils.secrets.get(scope="adzuna", key="app_key")
KEYWORD = dbutils.widgets.get("keyword").strip()
LOCATION = dbutils.widgets.get("location").strip()
PAGES = int(dbutils.widgets.get("pages"))

TABLE = "emploi.bronze.offres_adzuna"

# COMMAND ----------

# Call the API page by page
import time
import requests

URL = "https://api.adzuna.com/v1/api/jobs/fr/search/{page}"

postings = []
for page in range(1, PAGES + 1):
    params = {
        "app_id": APP_ID,
        "app_key": APP_KEY,
        "results_per_page": 50,
        "what": KEYWORD,
        "where": LOCATION,
        "content-type": "application/json",
    }
    response = requests.get(URL.format(page=page), params=params, timeout=30)
    response.raise_for_status()  # stop the notebook if the API returns an error
    results = response.json().get("results", [])
    print(f"Page {page}: {len(results)} postings")
    if not results:
        break  # no more postings
    postings.extend(results)
    time.sleep(1)  # short pause to respect the API rate limits

print(f"Total fetched: {len(postings)} postings")

# COMMAND ----------

# Keep the useful fields in a flat structure
from datetime import datetime, timezone

def to_row(p):
    return {
        "id": str(p.get("id")),
        "titre": p.get("title"),
        "entreprise": (p.get("company") or {}).get("display_name"),
        "lieu": (p.get("location") or {}).get("display_name"),
        "region": ", ".join((p.get("location") or {}).get("area", [])),
        "categorie": (p.get("category") or {}).get("label"),
        "type_contrat": p.get("contract_type"),
        "temps_travail": p.get("contract_time"),
        "salaire_min": float(p["salary_min"]) if p.get("salary_min") is not None else None,
        "salaire_max": float(p["salary_max"]) if p.get("salary_max") is not None else None,
        "date_publication": p.get("created"),
        "description": p.get("description"),
        "url": p.get("redirect_url"),
        "recherche_metier": KEYWORD,
        "date_ingestion": datetime.now(timezone.utc),
    }

schema = """id STRING, titre STRING, entreprise STRING, lieu STRING, region STRING,
categorie STRING, type_contrat STRING, temps_travail STRING,
salaire_min DOUBLE, salaire_max DOUBLE, date_publication STRING,
description STRING, url STRING, recherche_metier STRING, date_ingestion TIMESTAMP"""

df = spark.createDataFrame([to_row(p) for p in postings], schema=schema).dropDuplicates(["id"])
display(df.limit(10))

# COMMAND ----------

# Write to the bronze table without duplicates
# (existing postings are updated, new ones are inserted)
df.limit(0).write.mode("ignore").saveAsTable(TABLE)  # creates the empty table on the first run
df.createOrReplaceTempView("new_postings")

spark.sql(f"""
MERGE INTO {TABLE} AS t
USING new_postings AS n
ON t.id = n.id
WHEN MATCHED THEN UPDATE SET *
WHEN NOT MATCHED THEN INSERT *
""")

# COMMAND ----------

# Check: how many postings are in the table?
display(spark.sql(f"SELECT COUNT(*) AS nb_offres FROM {TABLE}"))
