WITH source_data AS (
    SELECT *
    FROM {{ source('gsheets', 'restaurant_commission_contracts') }}
),


-- It trims and casts the data to the appropriate data types for each column.

format_data AS (
    SELECT
        -- PK
        TRIM(CAST(contract_id AS STRING)) AS contract_id,

        -- FK
        TRIM(CAST(restaurant_id AS STRING)) AS crestaurant_id,

        -- Facts
        CAST(commission_pct AS INT) AS commission_pct,
        CAST(onboarding_fee AS INT) AS onboarding_fee,

        -- Dimensions
        TRIM(CAST(restaurant_name AS STRING)) AS crestaurant_name,
        CAST(effective_from AS DATE) AS effective_from,
        CAST(effective_to AS DATE) AS effective_to
    FROM source_data
)


SELECT 
    *
FROM format_data








)