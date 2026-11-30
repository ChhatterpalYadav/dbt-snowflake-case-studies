{% snapshot customers_snapshot %}

{{
    
    config(
        target_schema='snapshots',
        unique_key='customer_id',
        strategy='timestamp',
        updated_at='signup_ts'
    )

}}

select * from {{ source('raw', 'raw_customers') }}

{% endsnapshot %}