# Databricks notebook source
# MAGIC %md
# MAGIC # 00b - Ranger la clé Adzuna en lieu sûr (à faire une seule fois)
# MAGIC On enregistre `app_id` et `app_key` dans un **secret Databricks** (scope `adzuna`).
# MAGIC Ainsi la clé n'apparaît jamais en clair dans le code des autres notebooks.
# MAGIC
# MAGIC 1. Colle ton app_id et ton app_key dans les deux champs en haut.
# MAGIC 2. Clique sur **Run all**.
# MAGIC 3. La dernière cellule vide les champs : la clé ne reste pas dans ce notebook.

# COMMAND ----------

dbutils.widgets.text("app_id", "", "1. Adzuna app_id")
dbutils.widgets.text("app_key", "", "2. Adzuna app_key")

app_id = dbutils.widgets.get("app_id").strip()
app_key = dbutils.widgets.get("app_key").strip()
assert app_id and app_key, "Remplis app_id et app_key en haut du notebook, puis relance."

# COMMAND ----------

# Création du coffre (scope) et enregistrement des deux valeurs
from databricks.sdk import WorkspaceClient

w = WorkspaceClient()
if "adzuna" not in [s.name for s in w.secrets.list_scopes()]:
    w.secrets.create_scope(scope="adzuna")

w.secrets.put_secret(scope="adzuna", key="app_id", string_value=app_id)
w.secrets.put_secret(scope="adzuna", key="app_key", string_value=app_key)

print("Clé enregistrée dans le scope 'adzuna' :", [s.key for s in w.secrets.list_secrets(scope="adzuna")])

# COMMAND ----------

# On efface les champs pour que la clé ne reste pas visible dans ce notebook
dbutils.widgets.removeAll()
print("Champs effacés. Tu peux fermer ce notebook.")
