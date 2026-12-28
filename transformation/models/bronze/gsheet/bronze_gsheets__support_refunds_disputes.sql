WITH source_data AS (
    SELECT *
    FROM {{ source('gsheets', 'support_refunds_disputes') }}
),


-- It trims and casts the data to the appropriate data types for each column.
format_data AS (
    SELECT
        -- PK
        TRIM(CAST(ticket_id AS STRING)) AS ticket_id,

        --FK
        LOWER(TRIM(CAST(order_id AS STRING))) AS order_id
,

        --Support refund facts
        CAST(refund_amount AS DOUBLE) AS refund_amount,

        --Support refund dimensions
        TRIM(CAST(reason AS STRING)) AS reason,
        TRIM(CAST(status AS STRING)) AS status,
        CAST(created_at AS TIMESTAMP) AS created_at
    FROM source_data 
)




SELECT 
    *
FROM format_data