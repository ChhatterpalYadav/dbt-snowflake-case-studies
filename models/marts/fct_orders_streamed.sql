{{
    config(
        materialized='incremental',
        incremental_strategy='merge',
        unique_key='order_id'
    )
}}

select
    order_id,
    customer_id,
    ordered_at,
    order_status,
    loaded_at
from {{ ref('stg_orders_incremental') }}

{% if is_incremental() %}
where loaded_at > (select max(loaded_at) from {{ this }})
{% endif %}