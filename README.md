# Marché de l'emploi data en France · Databricks

Pipeline de données qui récupère les offres d'emploi data publiées en France, les nettoie et les rend interrogeables **en français** avec Databricks Genie.

> **Question métier :** où recrute-t-on en data en France, qui recrute, en CDI ou non, et à quel salaire ?

Exemple de réponse de Genie à « Quelles sont les 5 régions qui publient le plus d'offres ? » : Île-de-France (117), Occitanie (18), Nouvelle-Aquitaine (17), Auvergne-Rhône-Alpes (15). L'Île-de-France concentre 47 % des 250 offres.

## Stack

| | |
|---|---|
| Plateforme | Databricks Free Edition (calcul serverless) |
| Stockage | Tables Delta, Unity Catalog (catalogue `emploi`) |
| Langages | Python (ingestion API), SQL (transformations) |
| Source | [API Adzuna](https://developer.adzuna.com) |
| Restitution | Espace Genie (questions en langage naturel) |

## Architecture (médaillon)

```
API Adzuna ──01_ingest_adzuna──▶ BRONZE ──02_silver_offres──▶ SILVER ──03_gold_tables──▶ GOLD ──▶ Genie
   (JSON)      (Python, MERGE)   offres brutes   (SQL)       offres propres   (SQL)     4 tables métier
       ▲
  secret scope « adzuna » (clé API, jamais dans le code)
```

| Couche | Table(s) | Rôle |
|---|---|---|
| Bronze | `emploi.bronze.offres_adzuna` | Offres brutes, une ligne par offre, chargées par `MERGE` (pas de doublon) |
| Silver | `emploi.silver.offres` | Dates typées, lieu découpé en région / département, CDI / CDD traduits, salaires aberrants écartés |
| Gold | `offres`, `offres_par_region`, `top_recruteurs`, `offres_par_jour` | Tables métier documentées (commentaires de tables et colonnes) pour l'analyse et Genie |

## Notebooks

| Ordre | Notebook | Ce qu'il fait |
|---|---|---|
| 1 | [`00_setup.py`](notebooks/00_setup.py) | Crée le catalogue `emploi` et les schémas `bronze`, `silver`, `gold` |
| 2 | [`00b_cle_adzuna.py`](notebooks/00b_cle_adzuna.py) | Range `app_id` / `app_key` dans un secret scope (une seule fois) |
| 3 | [`01_ingest_adzuna.py`](notebooks/01_ingest_adzuna.py) | Appelle l'API page par page et charge la couche bronze |
| 4 | [`02_silver_offres.sql`](notebooks/02_silver_offres.sql) | Nettoie et normalise les offres |
| 5 | [`03_gold_tables.sql`](notebooks/03_gold_tables.sql) | Construit les tables métier |

Tous les notebooks sont **idempotents** : on peut les relancer sans créer de doublons ni d'erreurs.

## Lancer le projet

1. Créer un compte [Databricks Free Edition](https://www.databricks.com/learn/free-edition) et une clé [Adzuna](https://developer.adzuna.com).
2. Importer le dossier `notebooks/` dans le Workspace Databricks.
3. Lancer `00_setup`, puis `00b_cle_adzuna` (saisir la clé dans les champs en haut), puis `01`, `02`, `03` dans l'ordre, sur le calcul **Serverless**.
4. Créer un espace Genie sur les 4 tables `emploi.gold.*`.

## Bonnes pratiques mises en œuvre

- **Sécurité** : clé API dans un secret scope, lue avec `dbutils.secrets.get`, jamais en clair.
- **Qualité** : contrôle d'unicité des offres, fonctions tolérantes (`try_element_at`, `try_to_timestamp`) face aux données incomplètes.
- **Documentation** : commentaires sur les tables et colonnes gold, réutilisés par Genie.
- **Reproductibilité** : setup scripté, traitements relançables.

## Limites et pistes

- 250 offres pour le mot-clé « data » : élargir les recherches et planifier un Job quotidien pour avoir un historique.
- Seules 43 offres sur 250 indiquent un salaire : les moyennes sont à lire avec prudence.
- Pistes : extraire les compétences demandées (SQL, Python, Power BI…) des descriptions, ajouter un dashboard, intégrer l'API France Travail si l'accès est obtenu.

---
Données : offres fournies par [The Adzuna API](https://www.adzuna.fr).
