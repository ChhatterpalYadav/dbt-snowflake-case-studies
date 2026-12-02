{% macro standardize_channel(column_name) %}
    replace(replace(lower(trim({{ column_name }})), ' ', '_'), '-', '_')
{% endmacro %}