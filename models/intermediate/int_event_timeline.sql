select
    event_id,
    customer_id,
    channel,
    event_type,
    event_at,
    campaign_id,
    spend,
    row_number() over (
        partition by customer_id
        order by event_at, event_id
    ) as event_sequence,
    lag(event_type) over (
        partition by customer_id
        order by event_at, event_id
    ) as previous_event_type,
    datediff(
        'minute',
        lag(event_at) over (
            partition by customer_id
            order by event_at, event_id
        ),
        event_at
    ) as minutes_since_previous_event
from {{ ref('stg_marketing_events') }}