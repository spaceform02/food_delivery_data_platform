WITH source_data AS (
    SELECT *
    FROM {{ source('supabase', 'payments') }}
),


-- It trims and casts the data to the appropriate data types for each column.
format_data AS (
    SELECT
        -- PK
        TRIM(CAST(payment_id AS STRING)) AS payment_id,

        -- FKs
        TRIM(CAST(order_id AS STRING)) AS order_id,

        -- Payment Facts
        CAST(amount AS DOUBLE) AS amount,

        -- Payment Dimensions
        TRIM(CAST(payment_method AS STRING)) AS payment_method,
        TRIM(CAST(payment_status AS STRING)) AS payment_status,
        TRIM(CAST(currency AS STRING)) AS currency,
        TRIM(CAST(provider_txn_ref AS STRING)) AS provider_txn_ref,
        CAST(attempt_number AS INT) AS attempt_number,
        CAST(created_at AS TIMESTAMP) AS created_at,
        CAST(updated_at AS TIMESTAMP) AS updated_at  
    FROM source_data
)


SELECT 
    *
FROM format_data