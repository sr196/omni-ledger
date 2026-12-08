-- One row per successfully extracted HDFC credit card statement (id + execution_id).
-- Flattens output.card_details: account_details, credit_limits, rewards_summary, balances_and_dues.

with source as (
    select
        id,
        execution_id,
        file_path,
        created_at,
        safe.parse_json(data, wide_number_mode => 'round') as d
    from {{ ref('raw_hdfc_cc_statements') }}
    where status = 'FileProcessingStatus.SUCCESS'
      and data is not null
),

card as (
    select
        id,
        execution_id,
        file_path,
        created_at,
        d.output.card_details.account_details   as acc,
        d.output.card_details.credit_limits     as lim,
        d.output.card_details.rewards_summary   as rwd,
        d.output.card_details.balances_and_dues as bal
    from source
    where d.output is not null
)

select
    -- keys
    id,
    execution_id,
    file_path,
    created_at,

    -- account_details
    lax_string(acc.card_number)                                              as card_number,
    lax_string(acc.alternate_account_number)                                 as alternate_account_number,
    lax_string(acc.billing_period)                                           as billing_period,
    {{ parse_flexible_date("split(lax_string(acc.billing_period), ' to ')[safe_offset(0)]") }} as billing_period_start,
    {{ parse_flexible_date("split(lax_string(acc.billing_period), ' to ')[safe_offset(1)]") }} as billing_period_end,
    {{ parse_flexible_date("lax_string(acc.statement_date)") }}             as statement_date,
    {{ parse_flexible_date("lax_string(acc.payment_due_date)") }}           as payment_due_date,

    -- credit_limits
    lax_float64(lim.total_credit_limit)                                      as total_credit_limit,
    lax_float64(lim.available_credit_limit)                                  as available_credit_limit,
    lax_float64(lim.available_cash_limit)                                    as available_cash_limit,

    -- rewards_summary
    lax_int64(rwd.opening_balance)                                           as rewards_opening_balance,
    lax_int64(rwd.earned_points)                                             as rewards_earned_points,
    lax_int64(rwd.disbursed_points)                                          as rewards_disbursed_points,
    lax_int64(rwd.adjusted_or_lapsed_points)                                 as rewards_adjusted_or_lapsed_points,
    lax_int64(rwd.total_reward_points)                                       as rewards_total_points,
    lax_int64(rwd.points_expiring_in_30_days)                                as rewards_expiring_in_30_days,
    lax_int64(rwd.points_expiring_in_60_days)                                as rewards_expiring_in_60_days,

    -- balances_and_dues
    lax_float64(bal.previous_statement_dues)                                 as previous_statement_dues,
    lax_float64(bal.payments_credits_received)                               as payments_credits_received,
    lax_float64(bal.purchases_debits_current_cycle)                          as purchases_debits_current_cycle,
    lax_float64(bal.finance_charges)                                         as finance_charges,
    lax_float64(bal.total_amount_due)                                        as total_amount_due,
    lax_float64(bal.minimum_amount_due)                                      as minimum_amount_due

from card
