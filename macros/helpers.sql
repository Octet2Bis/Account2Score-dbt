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

{# "today", "1 day ago", "12 days ago". #}
{% macro ago(days) -%}
    case
        when {{ days }} = 0 then 'today'
        when {{ days }} = 1 then '1 day ago'
        else {{ days }} || ' days ago'
    end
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

{# Industry as written by a tool, mapped to the names used in target_industries. #}
{% macro clean_industry(col) -%}
    {%- set aliases = var("industry_aliases") -%}
    case lower(trim({{ col }}))
        {% for written, name in aliases.items() %}
        when '{{ written }}' then '{{ name }}'
        {% endfor %}
        else nullif(lower(trim({{ col }})), '')
    end
{%- endmacro %}

{# Work mode of a job post: remote | hybrid | onsite | unknown. Extra words such as a region are ignored. #}
{% macro clean_work_mode(col) -%}
    case
        when regexp_matches(lower({{ col }}), 'hybrid|hybride') then 'hybrid'
        when regexp_matches(lower({{ col }}), 'remote|télétravail|teletravail|à distance') then 'remote'
        when regexp_matches(lower({{ col }}), 'on-?site|office|sur site|présentiel') then 'onsite'
        else 'unknown'
    end
{%- endmacro %}
