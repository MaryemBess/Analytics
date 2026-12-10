# Databricks notebook source
# MAGIC %md
# MAGIC # 00 - Setup
# MAGIC This notebook creates the storage structure: the `emploi` catalog and its 3 schemas.
# MAGIC - **bronze**: raw job postings, as returned by the API
# MAGIC - **silver**: cleaned job postings
# MAGIC - **gold**: business-ready tables for analysis and Genie
# MAGIC
# MAGIC Safe to re-run: it only creates what is missing.

# COMMAND ----------

CATALOG = "emploi"

spark.sql(f"CREATE CATALOG IF NOT EXISTS {CATALOG}")
for schema in ["bronze", "silver", "gold"]:
    spark.sql(f"CREATE SCHEMA IF NOT EXISTS {CATALOG}.{schema}")

# COMMAND ----------

# Check: list the catalog's schemas
display(spark.sql(f"SHOW SCHEMAS IN {CATALOG}"))
