select
    order_id,
    customer_id,
    order_ts::timestamp as ordered_at,
    lower(trim(order_status)) as order_status,
    loaded_at
from {{ source('streaming', 'orders_staging') }}