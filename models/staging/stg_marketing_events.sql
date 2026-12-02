select
    event_id,
    customer_id,
    {{ standardize_channel('channel') }} as channel,
    lower(trim(event_type)) as event_type,
    event_ts::timestamp as event_at,
    campaign_id,
    spend,
    loaded_at
from {{ source('streaming', 'marketing_events_curated') }}