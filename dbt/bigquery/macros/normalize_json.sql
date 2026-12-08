{#
  macros/normalize_json.sql

  Generic JSON normalizer for BigQuery + dbt.
  Discovers the top-level keys in a STRING column holding JSON and
  generates one column per key. No keys are hardcoded.

  Usage (models/my_model_normalized.sql):

    select
      id,                              -- any other columns you want to keep
      {{ normalize_json(ref('my_table'), 'data') }}
    from {{ ref('my_table') }}

  Behaviour:
  - Scalar keys           -> STRING column (JSON_VALUE).
  - Keys that hold arrays -> native ARRAY<STRING> column. A key is treated as an
                             array only if every non-null value for it is an array.
                             Scalar elements are unwrapped; object elements stay
                             as JSON strings.
  - Nested objects        -> JSON string (JSON_QUERY). Expand them in a second
                             model by calling this macro on that column.
  - Column names are lowercased, non-alphanumerics become underscores.
  - Keys and array detection are computed at compile time from the table's
    current contents, so a new key appears the next time the model runs.
    For a very large table pass a sample:
      normalize_json(ref('t'), 'data', sample_limit=100000)
  - Only top-level keys are expanded (JSON_KEYS max depth = 1).
  - Everything is STRING, so cast downstream where you need numbers or dates.
#}

{% macro normalize_json(relation, json_column='data', sample_limit=none) %}

  {% if execute %}

    {# Step 1: discover distinct top-level keys #}
    {% set keys_query %}
      select distinct k as json_key
      from (
        select {{ json_column }} as j
        from {{ relation }}
        where {{ json_column }} is not null
        {% if sample_limit %} limit {{ sample_limit }} {% endif %}
      ),
      unnest(json_keys(safe.parse_json(j), 1)) as k
      order by json_key
    {% endset %}

    {% set keys = run_query(keys_query).columns[0].values() %}

    {# Step 2: for each key, find out if all its non-null values are arrays #}
    {% set type_parts = [] %}
    {% for key in keys %}
      {% set path = '$."' ~ key | replace('"', '\\"') ~ '"' %}
      {% do type_parts.append(
        "coalesce(logical_and(json_type(json_query(p, '" ~ path ~ "')) = 'array'), false) as k" ~ loop.index0
      ) %}
    {% endfor %}

    {% set is_array = [] %}
    {% if keys | length > 0 %}
      {% set type_query %}
        select {{ type_parts | join(',\n               ') }}
        from (
          select safe.parse_json({{ json_column }}) as p
          from {{ relation }}
          where {{ json_column }} is not null
          {% if sample_limit %} limit {{ sample_limit }} {% endif %}
        )
      {% endset %}
      {% set type_row = run_query(type_query).rows[0] %}
      {% for key in keys %}
        {% do is_array.append(type_row[loop.index0]) %}
      {% endfor %}
    {% endif %}

    {# Step 3: build one select expression per key #}
    {% set cols = [] %}
    {% for key in keys %}
      {% set alias = modules.re.sub('[^0-9a-zA-Z_]', '_', key) | lower %}
      {% set path = '$."' ~ key | replace('"', '\\"') ~ '"' %}
      {% if is_array[loop.index0] %}
        {% do cols.append(
          "array(select coalesce(json_value(e, '$'), e) from unnest(json_query_array(" ~ json_column ~ ", '" ~ path ~ "')) as e) as `" ~ alias ~ "`"
        ) %}
      {% else %}
        {% do cols.append(
          "coalesce(json_value(" ~ json_column ~ ", '" ~ path ~ "'), json_query(" ~ json_column ~ ", '" ~ path ~ "')) as `" ~ alias ~ "`"
        ) %}
      {% endif %}
    {% endfor %}

    {{ return(cols | join(',\n      ')) }}

  {% else %}

    {{ return('1 as placeholder') }}

  {% endif %}

{% endmacro %}
