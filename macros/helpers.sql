{# Domain as a key: lower case, no scheme, no www., no path, no trailing dot. #}
{% macro clean_domain(col) -%}
    nullif(
        rtrim(
            regexp_replace(
                regexp_replace(lower(trim({{ col }})), '^[a-z]+://', ''),
                '^www\.|/.*$', '', 'g'),
            '.'),
        '')
{%- endmacro %}

{% macro as_of() -%}
    cast('{{ var("as_of") }}' as date)
{%- endmacro %}

{% macro days_before_as_of(col) -%}
    date_diff('day', {{ col }}, {{ as_of() }})
{%- endmacro %}

{# Weight halved every half_life days. #}
{% macro decayed(weight, age_days, half_life) -%}
    ({{ weight }}) * pow(0.5, ({{ age_days }})::double / {{ half_life }})
{%- endmacro %}

{% macro sql_list(values) -%}
    ({% for v in values %}'{{ v }}'{% if not loop.last %}, {% endif %}{% endfor %})
{%- endmacro %}
