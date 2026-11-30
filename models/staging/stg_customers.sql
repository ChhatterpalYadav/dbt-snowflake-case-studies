select 
    customer_id,
    -- trim(first_name) as first_name,
    -- trim(last_name) as last_name,
    {{ format_name('first_name') }} as first_name,
    {{ format_name('last_name') }} as last_name,
    lower(trim(email)) as email,
    phone,
    signup_ts::timestamp as signed_up_at,
    (is_marketing_optin = 1) as is_marketing_opted_in
from {{ source('raw', 'raw_customers') }}