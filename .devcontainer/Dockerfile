# Shared image for the dbt dev containers (BigQuery and Postgres targets).
FROM mcr.microsoft.com/devcontainers/python:1-3.12-bookworm

# psql client for poking at the local Postgres warehouse.
# The base image's Yarn apt repo has an expired signing key that makes
# `apt-get update` fail; Yarn isn't needed here, so drop that source.
RUN rm -f /etc/apt/sources.list.d/yarn.list \
    && apt-get update \
    && apt-get install -y --no-install-recommends postgresql-client \
    && rm -rf /var/lib/apt/lists/*

# Install dbt and adapters. requirements.txt is copied on its own so this
# layer is only rebuilt when the pins change.
COPY dbt/requirements.txt /tmp/dbt-requirements.txt
RUN pip install --no-cache-dir -r /tmp/dbt-requirements.txt \
    && rm /tmp/dbt-requirements.txt
