# Databricks notebook source
# MAGIC %md
# MAGIC # 00b - Store the Adzuna API key securely (run once)
# MAGIC Saves `app_id` and `app_key` in a **Databricks secret scope** named `adzuna`,
# MAGIC so the key never appears in plain text in any notebook.
# MAGIC
# MAGIC 1. Paste your app_id and app_key into the two widgets at the top.
# MAGIC 2. Click **Run all**.
# MAGIC 3. The last cell clears the widgets, so the key does not stay in this notebook.

# COMMAND ----------

dbutils.widgets.text("app_id", "", "1. Adzuna app_id")
dbutils.widgets.text("app_key", "", "2. Adzuna app_key")

app_id = dbutils.widgets.get("app_id").strip()
app_key = dbutils.widgets.get("app_key").strip()
assert app_id and app_key, "Fill in app_id and app_key at the top of the notebook, then run again."

# COMMAND ----------

# Create the secret scope (if needed) and store both values
from databricks.sdk import WorkspaceClient

w = WorkspaceClient()
if "adzuna" not in [s.name for s in w.secrets.list_scopes()]:
    w.secrets.create_scope(scope="adzuna")

w.secrets.put_secret(scope="adzuna", key="app_id", string_value=app_id)
w.secrets.put_secret(scope="adzuna", key="app_key", string_value=app_key)

print("Key stored in scope 'adzuna':", [s.key for s in w.secrets.list_secrets(scope="adzuna")])

# COMMAND ----------

# Clear the widgets so the key is no longer visible in this notebook
dbutils.widgets.removeAll()
print("Widgets cleared. You can close this notebook.")
