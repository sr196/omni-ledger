# dbt projects

This folder holds two separate dbt projects, one for each warehouse:

| Project | Folder | Dev container | Warehouse |
| --- | --- | --- | --- |
| `omni_ledger_postgres` | [`postgres/`](postgres) | [`.devcontainer/postgres`](../.devcontainer/postgres) | A local `postgres:17` service started with the container (user/password `dbt`/`dbt`, database `omni_ledger`, data kept in a named volume) |
| `omni_ledger_bigquery` | [`bigquery/`](bigquery) | [`.devcontainer/bigquery`](../.devcontainer/bigquery) | BigQuery, using your host gcloud login |

Each project has its own `dbt_project.yml`, `profiles.yml`, `packages.yml` and `.sqlfluff` (set to the matching SQL dialect).

Both dev containers use the same image ([`.devcontainer/Dockerfile`](../.devcontainer/Dockerfile)). It installs everything in [`requirements.txt`](requirements.txt): dbt-core, dbt-bigquery, dbt-postgres and sqlfluff.

## Open a dev container

In VS Code, run **Dev Containers: Reopen in Container** and choose **dbt (Postgres)** or **dbt (BigQuery)**. The container opens in that project's folder. `DBT_PROJECT_DIR` and `DBT_PROFILES_DIR` point there too, so `dbt` commands work without extra flags.

### BigQuery setup

Settings go in `dbt/bigquery/.env`. The file is git-ignored. It is created from [`.env.example`](bigquery/.env.example) the first time the container starts, or you can copy it yourself:

```sh
GCP_PROJECT=my-gcp-project
BQ_DATASET=dbt_dev   # optional, default dbt_dev
BQ_LOCATION=EU       # optional, default EU
```

After you edit it, run **Dev Containers: Rebuild Container**. The values are read only when the container is created. (Exporting the variables in your shell doesn't work reliably: VS Code started from the Dock or Spotlight doesn't see them.)

Authenticate once, on the host or inside the container:

```sh
gcloud auth application-default login
```

## Common commands

Run these inside either container:

```sh
dbt debug    # check the connection
dbt deps     # install packages from packages.yml
dbt build    # run models, tests, seeds and snapshots
```
