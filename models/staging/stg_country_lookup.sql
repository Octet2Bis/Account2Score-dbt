-- Every way a country is written in the exports, mapped to one code.
select lower(code) as written, code, in_europe from {{ ref('ref_countries') }}
union
select lower(name), code, in_europe from {{ ref('ref_countries') }}
union
select lower(a.alias), c.code, c.in_europe
from {{ ref('ref_country_aliases') }} a
join {{ ref('ref_countries') }} c on a.code = c.code
