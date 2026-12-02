select
    event_id,
    customer_id,
    event_at
from {{ ref('stg_marketing_events') }}
where event_at is null
