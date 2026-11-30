select
    order_id,
    customer_id,
    order_ts::timestamp as ordered_at,
    lower(trim(order_status)) as order_status,
from {{ source('raw', 'raw_orders_header') }}