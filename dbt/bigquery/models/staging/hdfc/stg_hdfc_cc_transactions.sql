-- One row per transaction in output.transactions.transactions.
-- Key: id + execution_id + transaction_index. Join to stg_hdfc_cc_statements on id + execution_id.

with source as (
    select
        id,
        execution_id,
        safe.parse_json(data, wide_number_mode => 'round') as d
    from {{ ref('raw_hdfc_cc_statements') }}
    where status = 'FileProcessingStatus.SUCCESS'
      and data is not null
),

txns as (
    select
        s.id,
        s.execution_id,
        transaction_index,
        t
    from source as s,
        unnest(json_query_array(s.d.output.transactions.transactions)) as t
            with offset as transaction_index
),

parsed as (
    select
        id,
        execution_id,
        transaction_index,
        lax_string(t.date_time)                                          as date_time_raw,
        -- date_time arrives as 'dd/mm/yyyy hh:mi', 'dd/mm/yyyy| hh:mi', 'dd/mm/yyyy hh:mi EMI' or 'dd-Mon-yyyy'
        regexp_extract(lax_string(t.date_time), r'(\d{2}/\d{2}/\d{4}|\d{2}-[A-Za-z]{3}-\d{4})') as date_part,
        regexp_extract(lax_string(t.date_time), r'(\d{2}:\d{2})')        as time_part,
        lower(lax_string(t.type))                                        as transaction_type,
        lax_float64(t.amount)                                            as amount,
        lax_int64(t.rewards)                                             as reward_points,
        lax_string(t.description)                                        as description
    from txns
)

select
    id,
    execution_id,
    transaction_index,
    datetime(
        {{ parse_flexible_date('date_part') }},
        coalesce(safe.parse_time('%H:%M', time_part), time '00:00:00')
    )                                                                                       as transaction_at,
    {{ parse_flexible_date('date_part') }}                                                  as transaction_date,
    transaction_type,
    amount,
    case transaction_type when 'credit' then -amount else amount end                      as signed_amount,
    reward_points,
    description,
    regexp_contains(date_time_raw, r'\bEMI\b')                                             as is_emi,
    date_time_raw
from parsed
