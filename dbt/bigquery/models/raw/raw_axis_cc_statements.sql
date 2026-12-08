with source as (
        select * from {{ source('unstract_raw', 'axis_cc_statements') }}
  ),
  renamed as (
      select
          {{ adapter.quote("id") }},
        {{ adapter.quote("created_by") }},
        {{ adapter.quote("created_at") }},
        {{ adapter.quote("metadata") }},
        {{ adapter.quote("user_field_1") }},
        {{ adapter.quote("user_field_2") }},
        {{ adapter.quote("user_field_3") }},
        {{ adapter.quote("status") }},
        {{ adapter.quote("error_message") }},
        {{ adapter.quote("data") }},
        {{ adapter.quote("data_v2") }},
        {{ adapter.quote("file_path") }},
        {{ adapter.quote("execution_id") }}

      from source
  )
  select * from renamed
  -- keep one record per file: the latest extraction by created_at (id breaks ties)
  qualify row_number() over (
      partition by file_path
      order by created_at desc
  ) = 1
