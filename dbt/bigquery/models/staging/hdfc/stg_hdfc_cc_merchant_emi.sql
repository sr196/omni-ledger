-- One row per loan in output.merchant_emi.merchant_emi_loans.
-- Key: id + execution_id + loan_index. Join to stg_hdfc_cc_statements on id + execution_id.

with source as (
    select
        id,
        execution_id,
        safe.parse_json(data, wide_number_mode => 'round') as d
    from {{ ref('raw_hdfc_cc_statements') }}
    where status = 'FileProcessingStatus.SUCCESS'
      and data is not null
)

select
    s.id,
    s.execution_id,
    loan_index,
    lax_string(e.loan_number)                                      as loan_number,
    {{ parse_flexible_date("lax_string(e.booked_date)") }}         as booked_date,
    lax_float64(e.amount)                                          as loan_amount,
    lax_float64(e.interest_rate_pa)                                as interest_rate_pa,
    lax_int64(e.loan_tenure_months)                                as loan_tenure_months,
    lax_int64(e.balance_tenure_months)                             as balance_tenure_months,
    lax_float64(e.balance_principal_outstanding)                   as balance_principal_outstanding,
    lax_float64(e.balance_interest_payable)                        as balance_interest_payable
from source as s,
    unnest(json_query_array(s.d.output.merchant_emi.merchant_emi_loans)) as e
        with offset as loan_index
