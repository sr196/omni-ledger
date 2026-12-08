{#
  Parses a date string that Unstract may extract in different formats.
  Supported: 2026-09-21, 21 Sep, 2026, 21/09/2026, 21-Sep-2026. Anything else -> NULL.
#}
{% macro parse_flexible_date(expr) %}
  coalesce(
    safe.parse_date('%Y-%m-%d', trim({{ expr }})),
    safe.parse_date('%d %b, %Y', trim({{ expr }})),
    safe.parse_date('%d/%m/%Y', trim({{ expr }})),
    safe.parse_date('%d-%b-%Y', trim({{ expr }}))
  )
{% endmacro %}
