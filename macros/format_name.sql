{% macro format_name(column_name) %}
    initcap(trim({{ column_name }}))
{% endmacro %}